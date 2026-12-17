class_name StageDressing
extends RefCounted

## Density pass: fills the empty floor around and inside every stage.
## Everything added here is either
##   * flat floor art inside the walkable area (decals / rugs / tile zones, y <= 0.012), or
##   * props placed OUTSIDE the walkable bounds (beyond the wall colliders),
## so gameplay, pads, paths and colliders are untouched.

const C_CREAM := Color("#F4E8CC")
const C_CREAM_2 := Color("#E9D9B0")
const C_INK := Color("#2A211B")
const C_TEAL := Color("#2E7A74")
const C_TEAL_DARK := Color("#1F4F4C")
const C_RED := Color("#B8402F")
const C_GOLD := Color("#E0B23A")
const C_GOLD_LIGHT := Color("#F2D27A")
const C_STEEL_DARK := Color("#5E676B")
const C_WOOD := Color("#8A5A34")
const C_WOOD_LIGHT := Color("#A87347")
const C_WOOD_DARK := Color("#5E3C22")
const C_LEAF := Color("#4F7F3E")
const C_LEAF_LIGHT := Color("#6E9C4E")
const C_LEAF_DARK := Color("#3F6A34")
const C_CLAY := Color("#A8593A")
const C_CLAY_DARK := Color("#8A4630")
const C_TERRACOTTA := Color("#C46A4A")
const C_SACK := Color("#C2A878")
const C_SACK_DARK := Color("#A88E60")
const C_CURB := Color("#C9B79A")
const C_SIDEWALK := Color("#B3A48C")
const C_PAVE_LINE := Color("#6F6257")
const C_OCHRE := Color("#C9A063")
const C_OCHRE_LIGHT := Color("#D8B67C")
const C_ROSE := Color("#B97A66")
const C_ROSE_LIGHT := Color("#C98E7A")
const C_CREAM_WALL := Color("#C8B48E")
const C_CREAM_WALL_LIGHT := Color("#D8C8A4")
const C_BLUE_WALL := Color("#7E9AA3")
const C_BLUE_WALL_LIGHT := Color("#96AEB5")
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
const C_IRON_DARK := Color("#3A3633")
const C_IRON := Color("#3A3633")
const C_BREAD := Color("#D9A75E")
const C_SIGN_BG := Color("#1F4F4C")
const C_SIGN_FG := Color("#F2D27A")
const C_SIGN_BORDER := Color("#E9D9B0")
const C_SIGN_WARM_BG := Color("#F2E4C4")
const C_SIGN_WARM_FG := Color("#2A211B")
const C_DOWNTOWN := Color("#D2BE98")
const C_DOWNTOWN_LIGHT := Color("#E2D2B2")
const C_SAGE := Color("#7F9B82")
const C_NILE := Color("#2E668A")
const C_PRODUCE := Color("#C8402F")
const C_ORANGE := Color("#E08A2E")
const C_LEMON := Color("#E0C23A")
const C_AUBERGINE := Color("#6B3E6E")
const C_CABBAGE := Color("#8FB05A")
const FONT_TITLE := "res://assets/fonts/Lalezar-Regular.ttf"
const FONT_LABEL := "res://assets/fonts/Cairo-VariableFont_slnt,wght.ttf"

static var _tex_cache: Dictionary = {}


## Entry point, called from stage1_world.gd build_stage() after the stage builder.
static func dress(world: Node, root: Node3D, matte: LowPolyBuilder, metal: LowPolyBuilder, glass: LowPolyBuilder, layout: Dictionary, s: int) -> void:
	var bmin: Vector2 = layout["bounds_min_xz"]
	var bmax: Vector2 = layout["bounds_max_xz"]
	var entry: Vector3 = layout["street_entry"]
	var exitp: Vector3 = layout["street_exit"]
	var gap_z0: float = minf(entry.z, exitp.z) - 1.45
	var gap_z1: float = maxf(entry.z, exitp.z) + 1.65
	var fx: float = bmax.x + 1.25
	var fz: float = bmax.y + 1.25
	var th: Dictionary = _theme(s)

	_floor_art(world, root, layout, s, th)
	_in_field_clusters(world, matte, th, layout)
	if s <= 2:
		_alley_frame(world, root, matte, metal, glass, layout, s, th, fx, fz, gap_z0, gap_z1)
	elif s <= 4:
		_shop_frame(world, root, matte, metal, glass, layout, s, th, fx, fz, gap_z0, gap_z1)
	else:
		_hall_frame(world, root, matte, metal, glass, layout, s, th, fx, fz, gap_z0, gap_z1)


static func _theme(s: int) -> Dictionary:
	var t: Dictionary = {
		"wall_a": C_OCHRE, "wall_b": C_ROSE, "wall_c": C_CREAM_WALL,
		"wall_a_lt": C_OCHRE_LIGHT, "wall_b_lt": C_ROSE_LIGHT, "wall_c_lt": C_CREAM_WALL_LIGHT,
		"dado_a": C_TILE_WHITE, "dado_b": C_TILE_GREEN, "dado_c": C_TILE_RED,
		"awn_a": C_CREAM, "awn_b": C_RED,
		"zone_a": C_TILE_CREAM, "zone_b": C_TILE_GREEN, "zone_c": C_TILE_RED,
		"rug_base": C_RED, "rug_border": C_CREAM, "rug_accent": C_GOLD,
		"sidewalk": C_SIDEWALK, "side_line": C_PAVE_LINE, "cap": C_LEDGE,
		"stall_body": C_TEAL, "parasol_a": C_RED, "parasol_b": C_GOLD,
		"door": C_TEAL_DARK, "shutter": C_SHUTTER,
		"sign_style": 0,
	}
	match s:
		1:
			pass
		2:
			t["stall_body"] = C_TEAL_DARK
			t["zone_b"] = C_TILE_BLUE
		3:
			t["wall_a"] = C_CREAM_WALL
			t["wall_b"] = C_OCHRE_LIGHT
			t["wall_c"] = C_CREAM_WALL_LIGHT
			t["awn_a"] = C_CREAM
			t["awn_b"] = C_TEAL
			t["zone_b"] = C_TILE_BLUE
			t["stall_body"] = C_TEAL
			t["rug_base"] = C_TERRACOTTA
		4:
			t["wall_a"] = C_OCHRE_LIGHT
			t["wall_b"] = C_CREAM_WALL
			t["wall_c"] = C_ROSE_LIGHT
			t["awn_a"] = C_CREAM
			t["awn_b"] = C_RED
			t["zone_b"] = C_TILE_GREEN
		5:
			t["wall_a"] = C_ROSE_LIGHT
			t["wall_b"] = C_OCHRE_LIGHT
			t["wall_c"] = C_CREAM_WALL
			t["rug_base"] = C_TEAL_DARK
			t["rug_border"] = C_GOLD
			t["rug_accent"] = C_CREAM
		6:
			t["wall_a"] = C_OCHRE_LIGHT
			t["wall_b"] = C_CREAM_WALL_LIGHT
			t["wall_c"] = C_ROSE_LIGHT
			t["rug_base"] = C_TEAL_DARK
			t["rug_border"] = C_GOLD
			t["rug_accent"] = C_CREAM
			t["awn_a"] = C_CREAM
			t["awn_b"] = C_RED
		7:
			t["wall_a"] = C_DOWNTOWN
			t["wall_b"] = C_DOWNTOWN_LIGHT
			t["wall_c"] = C_LEDGE
			t["wall_a_lt"] = C_DOWNTOWN_LIGHT
			t["wall_b_lt"] = C_LEDGE
			t["wall_c_lt"] = C_DOWNTOWN_LIGHT
			t["dado_b"] = C_TILE_BLUE
			t["awn_a"] = C_CREAM
			t["awn_b"] = C_TEAL
			t["rug_base"] = Color("#7E2A1E")
			t["rug_border"] = C_GOLD
			t["rug_accent"] = C_CREAM
			t["stall_body"] = C_DOWNTOWN
			t["parasol_b"] = C_TEAL
			t["cap"] = C_DOWNTOWN_LIGHT
		8:
			t["wall_a"] = C_CREAM_WALL_LIGHT
			t["wall_b"] = C_OCHRE_LIGHT
			t["wall_c"] = C_TERRACOTTA
			t["dado_b"] = C_TILE_BLUE
			t["awn_a"] = C_CREAM
			t["awn_b"] = C_GOLD
			t["rug_base"] = C_TEAL
			t["rug_border"] = C_GOLD
			t["rug_accent"] = C_CREAM
			t["parasol_b"] = C_TEAL
		9:
			t["wall_a"] = C_SAGE
			t["wall_b"] = C_CREAM_WALL_LIGHT
			t["wall_c"] = C_CREAM_WALL
			t["dado_b"] = C_TILE_GREEN
			t["awn_a"] = C_CREAM
			t["awn_b"] = C_TEAL
			t["rug_base"] = Color("#3E5B48")
			t["rug_border"] = C_GOLD
			t["rug_accent"] = C_CREAM
			t["stall_body"] = C_WOOD
			t["parasol_b"] = C_TEAL
		10:
			t["wall_a"] = C_CREAM_WALL_LIGHT
			t["wall_b"] = C_DOWNTOWN
			t["wall_c"] = C_OCHRE_LIGHT
			t["dado_b"] = C_TILE_BLUE
			t["awn_a"] = C_CREAM
			t["awn_b"] = C_TEAL
			t["rug_base"] = C_TEAL_DARK
			t["rug_border"] = C_GOLD
			t["rug_accent"] = C_CREAM
			t["stall_body"] = C_DOWNTOWN_LIGHT
			t["parasol_b"] = C_TEAL
	return t


# ============================================================================
# FLOOR ART (flat, inside the walkable area, below pad rings at y = 0.028)
# ============================================================================

static func _floor_art(world: Node, root: Node3D, layout: Dictionary, s: int, th: Dictionary) -> void:
	var bmin: Vector2 = layout["bounds_min_xz"]
	var bmax: Vector2 = layout["bounds_max_xz"]
	var base_y: float = 0.0045
	if s <= 4:
		# Checkered tile zones in the two front corners (visual zones, fully walkable)
		var zr_tex: Texture2D = world._get_tile_tex("dz_%s_%s_%s" % [th["zone_a"].to_html(false), th["zone_b"].to_html(false), th["zone_c"].to_html(false)], th["zone_a"], th["zone_b"], th["zone_c"], 8)
		_floor_quad(root, Vector3(bmax.x - 2.00, 0.0, 3.75), Vector2(2.40, 3.9), 0.0, zr_tex, Vector2(1.1, 1.85), 0.0052)
		_floor_quad(root, Vector3(bmin.x + 1.35, 0.0, 3.75), Vector2(2.30, 3.9), 0.0, zr_tex, Vector2(1.05, 1.85), 0.0052)
		# warm lane strip from the street gate toward the pads (subtle cream paving)
		var lane_tex: Texture2D = world._get_pave_tex("lane_%s" % C_TILE_CREAM.to_html(false), C_TILE_CREAM, C_GROUT)
		_floor_quad(root, Vector3(bmax.x - 1.30, 0.0, 2.05), Vector2(3.15, 1.45), 0.0, lane_tex, Vector2(2.0, 0.95), 0.0044)
		var stain_tex: Texture2D = _stain_tex()
		_stain(root, Vector3(2.15, 0.0, 5.35), 1.5, 0.0, stain_tex, Color(0.16, 0.11, 0.07, 0.22))
		_stain(root, Vector3(-2.45, 0.0, -0.35), 1.1, 1.1, stain_tex, Color(0.16, 0.11, 0.07, 0.18))
		_stain(root, Vector3(4.35, 0.0, 0.25), 0.95, 2.0, stain_tex, Color(0.16, 0.11, 0.07, 0.16))
		_stain(root, Vector3(-4.55, 0.0, -3.35), 1.0, 0.6, stain_tex, Color(0.16, 0.11, 0.07, 0.15))
		_stain(root, Vector3(1.15, 0.0, 5.55), 0.85, 3.0, _puddle_tex(), Color(0.62, 0.72, 0.78, 0.34))
		_stain(root, Vector3(-1.75, 0.0, 5.6), 1.2, 1.7, stain_tex, Color(0.16, 0.11, 0.07, 0.20))
	else:
		var stain_tex2: Texture2D = _stain_tex()
		_stain(root, Vector3(2.15, 0.0, bmax.y - 0.9), 1.4, 0.0, stain_tex2, Color(0.16, 0.11, 0.07, 0.18))
		_stain(root, Vector3(-3.6, 0.0, 0.4), 1.1, 1.1, stain_tex2, Color(0.16, 0.11, 0.07, 0.14))

	# Serving-lane runner / rug in front of the counter (under the customer queue, flat)
	var rug_tex: Texture2D = _rug_tex("rug_%d" % s, th["rug_base"], th["rug_border"], th["rug_accent"])
	_floor_quad(root, Vector3(0.62, 0.0, -3.05), Vector2(1.95, 3.1), 0.0, rug_tex, Vector2(1.0, 1.0), 0.0075)


static func _floor_quad(root: Node3D, center: Vector3, size: Vector2, rot_y: float, tex: Texture2D, uv: Vector2, y: float) -> MeshInstance3D:
	var plane := PlaneMesh.new()
	plane.size = size
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = tex
	mat.uv1_scale = Vector3(uv.x, uv.y, 1.0)
	mat.roughness = 0.93
	mat.metallic = 0.0
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	var mi := MeshInstance3D.new()
	mi.name = "FloorArt"
	mi.mesh = plane
	mi.material_override = mat
	mi.position = Vector3(center.x, y, center.z)
	mi.rotation = Vector3(0.0, rot_y, 0.0)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)
	return mi


static func _stain(root: Node3D, pos: Vector3, diameter: float, rot: float, tex: Texture2D, tint: Color) -> void:
	var plane := PlaneMesh.new()
	plane.size = Vector2(diameter, diameter)
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = tex
	mat.albedo_color = tint
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.roughness = 0.55
	mat.metallic = 0.0
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	var mi := MeshInstance3D.new()
	mi.name = "FloorStain"
	mi.mesh = plane
	mi.material_override = mat
	mi.position = Vector3(pos.x, 0.0036, pos.z)
	mi.rotation = Vector3(0.0, rot, 0.0)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)


static func _stain_tex() -> ImageTexture:
	if _tex_cache.has("stain"):
		return _tex_cache["stain"]
	var sz: int = 48
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	for y in range(sz):
		for x in range(sz):
			var d: float = Vector2(float(x) - float(sz) * 0.5, float(y) - float(sz) * 0.5).length() / (float(sz) * 0.5)
			var a: float = clampf(1.0 - d, 0.0, 1.0)
			a = smoothstep(0.0, 1.0, a)
			img.set_pixel(x, y, Color(1.0, 1.0, 1.0, a))
	img.generate_mipmaps()
	_tex_cache["stain"] = ImageTexture.create_from_image(img)
	return _tex_cache["stain"]


static func _puddle_tex() -> ImageTexture:
	if _tex_cache.has("puddle"):
		return _tex_cache["puddle"]
	var sz: int = 64
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	for y in range(sz):
		for x in range(sz):
			var px: float = (float(x) / float(sz - 1)) * 2.0 - 1.0
			var py: float = (float(y) / float(sz - 1)) * 2.0 - 1.0
			var wob: float = 0.86 + 0.14 * sin(atan2(py, px) * 3.0 + 0.7)
			var d: float = Vector2(px, py * 1.5).length() / wob
			var a: float = clampf((1.0 - d) * 3.0, 0.0, 1.0)
			var rim: float = clampf((1.0 - absf(d - 0.82) * 9.0), 0.0, 1.0) * 0.35
			img.set_pixel(x, y, Color(1.0, 1.0, 1.0, clampf(a * 0.8 + rim, 0.0, 1.0)))
	img.generate_mipmaps()
	_tex_cache["puddle"] = ImageTexture.create_from_image(img)
	return _tex_cache["puddle"]


static func _rug_tex(key: String, base: Color, border: Color, accent: Color) -> ImageTexture:
	if _tex_cache.has(key):
		return _tex_cache[key]
	var sz: int = 128
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	img.fill(border)
	var m: int = 10
	img.fill_rect(Rect2i(m, m, sz - m * 2, sz - m * 2), base)
	# inner accent frame
	var f: int = 14
	img.fill_rect(Rect2i(f, f, sz - f * 2, 3), accent)
	img.fill_rect(Rect2i(f, sz - f - 3, sz - f * 2, 3), accent)
	img.fill_rect(Rect2i(f, f, 3, sz - f * 2), accent)
	img.fill_rect(Rect2i(sz - f - 3, f, 3, sz - f * 2), accent)
	# diamond motif across the field
	var step: int = 32
	var y0: int = f + 6
	while y0 + step <= sz - f - 4:
		var x0: int = f + 6
		while x0 + step <= sz - f - 4:
			var cx: int = x0 + step / 2
			var cy: int = y0 + step / 2
			for k in range(0, step / 2):
				var half: int = (step / 2 - 1 - k)
				img.fill_rect(Rect2i(cx - half, cy - step / 2 + k + 1, half * 2 + 1, 1), accent)
				img.fill_rect(Rect2i(cx - half, cy + step / 2 - k - 1, half * 2 + 1, 1), accent)
			img.fill_rect(Rect2i(cx - 3, cy - 3, 6, 6), border)
			x0 += step
		y0 += step
	img.generate_mipmaps()
	_tex_cache[key] = ImageTexture.create_from_image(img)
	return _tex_cache[key]


## Two low planter clusters on the front edge inside the bounds (they fill the bottom
## of the default view). The world adds matching box colliders for these centres.
static func in_field_cluster_centers(layout: Dictionary) -> Array:
	var bmin: Vector2 = layout["bounds_min_xz"]
	var bmax: Vector2 = layout["bounds_max_xz"]
	return [Vector3(bmin.x + 7.65, 0.0, bmax.y - 0.42), Vector3(bmin.x + 11.20, 0.0, bmax.y - 0.35)]


static func _in_field_clusters(world: Node, matte: LowPolyBuilder, th: Dictionary, layout: Dictionary) -> void:
	var centers: Array = in_field_cluster_centers(layout)
	for i in range(centers.size()):
		var c: Vector3 = centers[i]
		_planter(matte, c, 0.0, 1.34, C_WOOD, (C_PRODUCE if i == 0 else C_GOLD))
		_jars(matte, c + Vector3(0.0, 0.0, -0.62), 0.0, 2, (C_CLAY if i == 0 else C_CLAY_DARK), 0.86)
		world._add_plant(matte, c + Vector3(0.98, 0.0, -0.06), 0.9)


# ============================================================================
# SHARED BUILDING BLOCKS
# ============================================================================

static func _b(matte: LowPolyBuilder, xf: Transform3D, size: Vector3, pos: Vector3, col: Color, grounded: bool = true) -> void:
	var t := Transform3D(Basis.IDENTITY, pos)
	if grounded:
		matte.add_box_grounded(size, col, xf * t)
	else:
		matte.add_box_centered(size, col, xf * t)


static func _sign(root: Node3D, matte: LowPolyBuilder, center: Vector3, size: Vector2, rot_y: float, title: String, sub: String, title_px: int, sub_px: int, warm: bool) -> void:
	var xf := Transform3D(Basis(Vector3.UP, rot_y), center)
	var border_col: Color = C_GOLD if warm else C_SIGN_BORDER
	var bg_col: Color = C_SIGN_WARM_BG if warm else C_SIGN_BG
	var fg_col: Color = C_SIGN_WARM_FG if warm else C_SIGN_FG
	var sub_col: Color = C_RED if warm else C_SIGN_BORDER
	matte.add_box_centered(Vector3(size.x, size.y, 0.04), border_col, xf)
	matte.add_box_centered(Vector3(size.x - 0.09, size.y - 0.09, 0.048), bg_col, xf)

	var title_font: Font = load(FONT_TITLE) if ResourceLoader.exists(FONT_TITLE) else null
	var lbl := Label3D.new()
	lbl.text = title
	lbl.font = title_font
	lbl.font_size = title_px
	lbl.pixel_size = 0.0038
	lbl.modulate = fg_col
	lbl.outline_size = 0
	lbl.shaded = not warm
	lbl.double_sided = false
	lbl.text_direction = TextServer.DIRECTION_RTL
	lbl.rotation.y = rot_y
	lbl.position = xf * Vector3(0.0, size.y * (0.12 if not sub.is_empty() else 0.02), 0.034)
	root.add_child(lbl)

	if not sub.is_empty():
		var sub_font: Font = load(FONT_LABEL) if ResourceLoader.exists(FONT_LABEL) else null
		var subl := Label3D.new()
		subl.text = sub
		subl.font = sub_font
		subl.font_size = sub_px
		subl.pixel_size = 0.0038
		subl.modulate = sub_col
		subl.outline_size = 0
		subl.shaded = not warm
		subl.double_sided = false
		subl.text_direction = TextServer.DIRECTION_RTL
		subl.rotation.y = rot_y
		subl.position = xf * Vector3(0.0, -size.y * 0.24, 0.034)
		root.add_child(subl)


## Wall segment with cap and pilasters. p0/p1 on the ground (y ignored), axis aligned.
static func _wall_run(matte: LowPolyBuilder, p0: Vector3, p1: Vector3, height: float, col: Color, cap_col: Color, y: float = 0.0, gap_at: float = -1.0, gap_w: float = 1.0, door_col: Color = C_TEAL_DARK, dado: Dictionary = {}) -> void:
	var dx: float = p1.x - p0.x
	var dz: float = p1.z - p0.z
	var length: float = Vector2(dx, dz).length()
	if length < 0.4:
		return
	var rot_y: float = atan2(-dz, dx)
	var mid: Vector3 = Vector3((p0.x + p1.x) * 0.5, y, (p0.z + p1.z) * 0.5)
	var xf := Transform3D(Basis(Vector3.UP, rot_y), mid)
	var spans: Array = [[-length * 0.5, length * 0.5]]
	if gap_at >= 0.0 and gap_w > 0.0:
		var ga: float = clampf(gap_at - gap_w * 0.5, -length * 0.5 + 0.25, length * 0.5 - gap_w - 0.25)
		var gb: float = ga + gap_w
		spans = [[-length * 0.5, ga], [gb, length * 0.5]]
		# gate posts + decorative door leaf inside the gap
		for gx: float in [ga, gb]:
			_b(matte, xf, Vector3(0.42, height + 0.55, 0.46), Vector3(gx, 0.0, 0.0), col.lightened(0.06))
			_b(matte, xf, Vector3(0.54, 0.12, 0.56), Vector3(gx, height + 0.55, 0.0), cap_col, false)
			_b(matte, xf, Vector3(0.56, 0.10, 0.58), Vector3(gx, height * 0.5, 0.0), cap_col, false)
	for span in spans:
		var a: float = float(span[0])
		var b: float = float(span[1])
		var w: float = b - a
		if w < 0.15:
			continue
		var cx: float = (a + b) * 0.5
		_b(matte, xf, Vector3(w, height, 0.34), Vector3(cx, 0.0, 0.0), col)
		_b(matte, xf, Vector3(w + 0.04, 0.08, 0.44), Vector3(cx, height + 0.08, 0.0), cap_col, false)
		if not dado.is_empty():
			var dtex: Texture2D = dado["tex"]
			var dh: float = float(dado["h"])
			var dworld: Node = dado["world"]
			var droot: Node3D = dado["root"]
			dworld._add_textured_quad(droot, xf * Vector3(cx, dh * 0.5, 0.176), Vector2(w, dh), rot_y, dtex, Vector2(w / 1.35, dh / 0.9))
		# base skirting band
		_b(matte, xf, Vector3(w + 0.02, 0.16, 0.38), Vector3(cx, 0.0, 0.0), col.darkened(0.12))
		# pilasters for rhythm
		var n_p: int = maxi(2, int(round(w / 2.3)))
		for i in range(n_p + 1):
			var px: float = a + w * float(i) / float(n_p)
			if px <= a + 0.12:
				px += 0.12
			elif px >= b - 0.12:
				px -= 0.12
			_b(matte, xf, Vector3(0.30, height + 0.16, 0.44), Vector3(px, 0.0, 0.0), col.lightened(0.07))
			_b(matte, xf, Vector3(0.38, 0.09, 0.52), Vector3(px, height + 0.16, 0.0), cap_col, false)



## Small painted plaques centred between the wall pilasters (local +z face only).
static func _wall_posters(root: Node3D, matte: LowPolyBuilder, p0: Vector3, p1: Vector3, height: float, gap_at: float, gap_w: float, texts: Array) -> void:
	var dx: float = p1.x - p0.x
	var dz: float = p1.z - p0.z
	var length: float = Vector2(dx, dz).length()
	if length < 0.4:
		return
	var rot_y: float = atan2(-dz, dx)
	var mid := Vector3((p0.x + p1.x) * 0.5, 0.0, (p0.z + p1.z) * 0.5)
	var xf := Transform3D(Basis(Vector3.UP, rot_y), mid)
	var spans: Array = [[-length * 0.5, length * 0.5]]
	if gap_at >= 0.0 and gap_w > 0.0:
		var ga: float = clampf(gap_at - gap_w * 0.5, -length * 0.5 + 0.25, length * 0.5 - gap_w - 0.25)
		spans = [[-length * 0.5, ga], [ga + gap_w, length * 0.5]]
	var ti: int = 0
	for span in spans:
		var a: float = float(span[0])
		var b: float = float(span[1])
		var w: float = b - a
		if w < 2.0:
			continue
		var n_p: int = maxi(2, int(round(w / 2.3)))
		for i in range(n_p):
			if ti >= texts.size():
				return
			var pa: float = a + w * float(i) / float(n_p)
			var pb: float = a + w * float(i + 1) / float(n_p)
			var cell: float = pb - pa
			var title: String = str(texts[ti])
			# narrower plaque for long names
			var sw: float = minf(1.30, cell * 0.66)
			var px: int = 46 if title.length() <= 11 else 38
			_sign(root, matte, xf * Vector3((pa + pb) * 0.5, height * 0.64, 0.205), Vector2(sw, 0.44), rot_y, title, "", px, 0, (ti % 2 == 0))
			ti += 1


## Shuttered window built in the local frame xf (local +z is the wall normal).
static func _window(matte: LowPolyBuilder, xf: Transform3D, u: float, y: float, z: float, w: float = 0.92, h: float = 1.32) -> void:
	_b(matte, xf, Vector3(w, h, 0.08), Vector3(u, y, z), C_WIN_FRAME, false)
	_b(matte, xf, Vector3(w - 0.18, h - 0.20, 0.04), Vector3(u, y, z + 0.04), C_WIN_PANE, false)
	var slat_basis := Basis(Vector3.RIGHT, 0.42)
	for k in range(5):
		var sy: float = y - h * 0.36 + float(k) * (h * 0.18)
		matte.add_box_centered(Vector3(w - 0.16, 0.05, 0.035), C_SHUTTER, xf * Transform3D(slat_basis, Vector3(u, sy, z + 0.075)))
	# sill
	_b(matte, xf, Vector3(w + 0.20, 0.08, 0.16), Vector3(u, y - h * 0.5 - 0.04, z + 0.03), C_LEDGE, false)


## Background building block whose camera-facing (+local z) side is decorated.
static func _backdrop(world: Node, root: Node3D, matte: LowPolyBuilder, metal: LowPolyBuilder, xf_origin: Vector3, rot_y: float, w: float, h: float, d: float, wall_col: Color, patch_col: Color, dado_cols: Array, seed_val: int, opts: Dictionary) -> void:
	var xf := Transform3D(Basis(Vector3.UP, rot_y), Vector3(xf_origin.x, 0.0, xf_origin.z))
	_b(matte, xf, Vector3(w, h, d), Vector3(0.0, 0.0, 0.0), wall_col)
	_b(matte, xf, Vector3(w + 0.22, 0.24, d + 0.22), Vector3(0.0, h, 0.0), C_ROOF, false)
	_b(matte, xf, Vector3(w + 0.07, 0.07, d + 0.07), Vector3(0.0, h * 0.52, 0.0), C_LEDGE, false)
	_b(matte, xf, Vector3(w + 0.10, 0.34, d + 0.10), Vector3(0.0, 0.0, 0.0), wall_col.darkened(0.14))

	var wall_tex: Texture2D = world._get_wall_tex("dw_%d_%s" % [seed_val, wall_col.to_html(false)], wall_col, patch_col, seed_val)
	var face_z: float = d * 0.5
	world._add_textured_quad(root, xf * Vector3(0.0, h * 0.5, face_z + 0.012), Vector2(w, h), rot_y, wall_tex, Vector2(w / 3.0, h / 3.0))
	if dado_cols.size() >= 3:
		var tile_tex: Texture2D = world._get_tile_tex("dt_%s_%s_%s" % [dado_cols[0].to_html(false), dado_cols[1].to_html(false), dado_cols[2].to_html(false)], dado_cols[0], dado_cols[1], dado_cols[2], 8)
		world._add_textured_quad(root, xf * Vector3(0.0, 0.65, face_z + 0.02), Vector2(w, 1.3), rot_y, tile_tex, Vector2(w / 1.5, 0.95))

	# corbel under the roof line
	for i in range(int(w / 1.5)):
		var u: float = -w * 0.5 + 0.75 + float(i) * 1.5
		_b(matte, xf, Vector3(0.34, 0.20, d + 0.18), Vector3(u, h - 0.26, 0.0), wall_col.lightened(0.10), false)

	var n_win: int = int(opts.get("windows", 2))
	var wy: float = float(opts.get("win_y", maxf(2.3, h * 0.62)))
	for i in range(n_win):
		var u2: float = -w * 0.5 + w * (float(i) + 0.5) / float(n_win)
		if opts.has("door_u") and absf(u2 - float(opts["door_u"])) < 1.1:
			continue
		if n_win == 1:
			u2 = float(opts.get("win_u", 0.0))
		_window(matte, xf, u2, wy, face_z, 0.92, 1.32)

	if opts.has("door_u"):
		var du: float = float(opts["door_u"])
		_b(matte, xf, Vector3(1.15, 2.25, 0.10), Vector3(du, 0.0, face_z + 0.02), C_LEDGE)
		_b(matte, xf, Vector3(0.92, 2.05, 0.08), Vector3(du, 0.0, face_z + 0.07), opts.get("door_col", C_TEAL_DARK))
		_b(matte, xf, Vector3(0.06, 2.05, 0.10), Vector3(du, 1.0, face_z + 0.09), C_WOOD_DARK, false)
		# step
		_b(matte, xf, Vector3(1.5, 0.14, 0.5), Vector3(du, 0.0, face_z + 0.30), C_CURB)

	if opts.has("awning"):
		var aw: Dictionary = opts["awning"]
		var au: float = float(aw.get("u", 0.0))
		var ay: float = float(aw.get("y", 2.9))
		var aw_w: float = float(aw.get("w", 2.6))
		var cols: Array = aw.get("cols", [C_CREAM, C_RED])
		var n_s: int = maxi(4, int(round(aw_w / 0.42)))
		var sw: float = aw_w / float(n_s)
		var tilt := Basis(Vector3.RIGHT, 0.30)
		for i in range(n_s):
			var scol: Color = cols[i % cols.size()]
			matte.add_box_centered(Vector3(sw, 0.055, 1.15), scol, xf * Transform3D(tilt, Vector3(au - aw_w * 0.5 + (float(i) + 0.5) * sw, ay, face_z + 0.52)))
		# valance + brackets
		for sx: float in [-1.0, 1.0]:
			_b(matte, xf, Vector3(0.06, 0.06, 1.1), Vector3(au + sx * (aw_w * 0.5 - 0.1), ay - 0.22, face_z + 0.50), C_WOOD_DARK, false)
		_b(matte, xf, Vector3(aw_w, 0.20, 0.05), Vector3(au, ay - 0.24, face_z + 1.02), cols[0] if cols.size() > 0 else C_CREAM, false)

	if opts.has("balcony"):
		var bc: Dictionary = opts["balcony"]
		var bu: float = float(bc.get("u", 0.0))
		var by: float = float(bc.get("y", 3.4))
		var bw: float = float(bc.get("w", 2.2))
		_b(matte, xf, Vector3(bw, 0.14, 0.85), Vector3(bu, by, face_z + 0.42), C_LEDGE, false)
		var rail_col: Color = bc.get("col", C_IRON_DARK)
		_b(matte, xf, Vector3(bw, 0.07, 0.07), Vector3(bu, by + 0.95, face_z + 0.80), rail_col, false)
		for i in range(int(bw / 0.28) + 1):
			var ru: float = bu - bw * 0.5 + float(i) * 0.28
			_b(matte, xf, Vector3(0.04, 0.90, 0.04), Vector3(ru, by + 0.10, face_z + 0.80), rail_col, false)
		for sx in [-1.0, 1.0]:
			_b(matte, xf, Vector3(0.06, 0.90, 0.80), Vector3(bu + sx * (bw * 0.5 - 0.03), by + 0.10, face_z + 0.42), rail_col, false)

	if opts.has("sign"):
		var sg: Dictionary = opts["sign"]
		var sp: Vector3 = xf * Vector3(float(sg.get("u", 0.0)), float(sg.get("y", 3.0)), face_z + 0.10)
		_sign(root, matte, sp, sg.get("size", Vector2(2.2, 0.62)), rot_y, str(sg.get("title", "")), str(sg.get("sub", "")), int(sg.get("px", 72)), int(sg.get("spx", 30)), bool(sg.get("warm", false)))

	if opts.has("ac"):
		for au2 in opts["ac"]:
			var au3: float = float(au2)
			_b(matte, xf, Vector3(0.85, 0.55, 0.42), Vector3(au3, float(opts.get("ac_y", 3.0)), face_z + 0.21), C_LEDGE, false)
			_b(matte, xf, Vector3(0.62, 0.30, 0.05), Vector3(au3, float(opts.get("ac_y", 3.0)) + 0.05, face_z + 0.44), C_STEEL_DARK, false)



# ============================================================================
# PROPS
# ============================================================================

static func _crate(matte: LowPolyBuilder, pos: Vector3, size: Vector3, rot_y: float, wood: Color, fruit_col: Color) -> void:
	var xf := Transform3D(Basis(Vector3.UP, rot_y), Vector3(pos.x, pos.y, pos.z))
	_b(matte, xf, Vector3(size.x, size.y, size.z), Vector3.ZERO, wood)
	var dark: Color = wood.darkened(0.30)
	var light: Color = wood.lightened(0.10)
	for k in range(3):
		var yy: float = size.y * (0.20 + 0.30 * float(k)) - size.y * 0.5
		_b(matte, xf, Vector3(size.x + 0.05, 0.05, size.z + 0.05), Vector3(0.0, yy, 0.0), dark, false)
	_b(matte, xf, Vector3(size.x + 0.05, 0.05, size.z + 0.05), Vector3(0.0, size.y * 0.5 - 0.025, 0.0), light, false)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			_b(matte, xf, Vector3(0.075, size.y + 0.05, 0.075), Vector3(sx * (size.x * 0.5 - 0.02), 0.0, sz * (size.z * 0.5 - 0.02)), dark)
	if fruit_col.a > 0.0:
		var nx: int = maxi(1, int(round(size.x / 0.19)))
		var nz: int = maxi(1, int(round(size.z / 0.19)))
		for ix in range(nx):
			for iz in range(nz):
				var fx: float = -size.x * 0.5 + 0.11 + float(ix) * (size.x - 0.22) / maxf(1.0, float(nx - 1))
				var fz2: float = -size.z * 0.5 + 0.11 + float(iz) * (size.z - 0.22) / maxf(1.0, float(nz - 1))
				var fy: float = size.y + 0.06 + 0.035 * float((ix + iz) % 2)
				var tone: float = 0.10 * float((ix * 3 + iz) % 3) - 0.08
				var fc: Color = fruit_col.lightened(tone) if tone >= 0.0 else fruit_col.darkened(-tone)
				matte.add_sphere(0.088, 6, 4, fc, Vector3.ONE, xf * Transform3D(Basis.IDENTITY, Vector3(fx, fy, fz2)))


static func _jar_xf(matte: LowPolyBuilder, xf: Transform3D, pos: Vector3, sc: float, col: Color) -> void:
	var pts: Array[Vector2] = [
		Vector2(0.0, 0.0), Vector2(0.19, 0.0), Vector2(0.26, 0.10), Vector2(0.30, 0.34),
		Vector2(0.26, 0.58), Vector2(0.17, 0.72), Vector2(0.20, 0.80), Vector2(0.15, 0.84), Vector2(0.0, 0.84),
	]
	matte.add_lathe(pts, 10, col, xf * Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * sc), pos))
	matte.add_cylinder_grounded(0.205 * sc, 0.205 * sc, 0.06 * sc, 10, col.darkened(0.30), xf * Transform3D(Basis.IDENTITY, pos + Vector3(0.0, 0.79 * sc, 0.0)))


static func _jars(matte: LowPolyBuilder, pos: Vector3, rot_y: float, count: int, col: Color, sc: float = 1.0) -> void:
	var xf := Transform3D(Basis(Vector3.UP, rot_y), pos)
	for i in range(count):
		var ox: float = (float(i) - float(count - 1) * 0.5) * 0.58 * sc
		var oz: float = 0.16 * sc * float((i % 2) * 2 - 1)
		var scol: Color = col if (i % 2 == 0) else col.darkened(0.10)
		_jar_xf(matte, xf, Vector3(ox, 0.0, oz), sc * (0.92 + 0.12 * float((i * 7) % 3)), scol)


static func _sack_xf(matte: LowPolyBuilder, xf: Transform3D, pos: Vector3, sc: float, col: Color) -> void:
	matte.add_sphere(0.40 * sc, 8, 5, col, Vector3(1.05, 0.62, 0.78), xf * Transform3D(Basis.IDENTITY, pos + Vector3(0.0, 0.26 * sc, 0.0)))
	matte.add_cone_centered(0.12 * sc, 0.20 * sc, 6, col.darkened(0.12), xf * Transform3D(Basis(Vector3.RIGHT, PI), pos + Vector3(0.34 * sc, 0.44 * sc, 0.0)))
	matte.add_sphere(0.055 * sc, 5, 4, C_WOOD_DARK, Vector3.ONE, xf * Transform3D(Basis.IDENTITY, pos + Vector3(0.40 * sc, 0.60 * sc, 0.0)))


static func _sack_pile(matte: LowPolyBuilder, pos: Vector3, rot_y: float, count: int = 3) -> void:
	var xf := Transform3D(Basis(Vector3.UP, rot_y), pos)
	var cols: Array[Color] = [C_SACK, C_SACK_DARK, C_SACK.lightened(0.10)]
	_sack_xf(matte, xf, Vector3(-0.36, 0.0, 0.02), 1.0, cols[0])
	if count >= 2:
		_sack_xf(matte, xf, Vector3(0.34, 0.0, -0.04), 0.95, cols[1])
	if count >= 3:
		_sack_xf(matte, xf, Vector3(0.0, 0.33, 0.0), 0.95, cols[2])
	if count >= 4:
		_sack_xf(matte, xf, Vector3(0.80, 0.0, 0.10), 0.9, cols[1])


static func _basket(matte: LowPolyBuilder, xf: Transform3D, pos: Vector3, r: float, rim_col: Color, fruit: Color, seed_val: int = 1) -> void:
	matte.add_cylinder_grounded(r, r * 0.80, 0.30, 10, C_WOOD_LIGHT, xf * Transform3D(Basis.IDENTITY, pos))
	matte.add_cylinder_grounded(r * 1.02, r * 1.02, 0.05, 10, rim_col, xf * Transform3D(Basis.IDENTITY, pos + Vector3(0.0, 0.26, 0.0)))
	matte.add_cylinder_grounded(r * 0.86, r * 0.86, 0.03, 10, fruit.darkened(0.15), xf * Transform3D(Basis.IDENTITY, pos + Vector3(0.0, 0.29, 0.0)))
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val * 7919 + 13
	for i in range(8):
		var a: float = float(i) / 8.0 * TAU
		var rr: float = r * rng.randf_range(0.0, 0.52)
		var tone: float = rng.randf_range(-0.12, 0.14)
		var fc: Color = fruit.lightened(tone) if tone >= 0.0 else fruit.darkened(-tone)
		matte.add_sphere(r * 0.36, 6, 4, fc, Vector3.ONE, xf * Transform3D(Basis.IDENTITY, pos + Vector3(cos(a) * rr, 0.36 + rng.randf_range(0.0, 0.09), sin(a) * rr)))


static func _basket_ground(matte: LowPolyBuilder, pos: Vector3, rot_y: float, r: float, fruit: Color, seed_val: int = 1) -> void:
	_basket(matte, Transform3D(Basis(Vector3.UP, rot_y), pos), Vector3.ZERO, r, C_WOOD, fruit, seed_val)


static func _fuel_jars(glass: LowPolyBuilder, matte: LowPolyBuilder, xf: Transform3D, base: Vector3, liquid: Color, count: int = 3) -> void:
	for i in range(count):
		var p: Vector3 = base + Vector3((float(i) - float(count - 1) * 0.5) * 0.36, 0.0, 0.0)
		glass.add_cylinder_grounded(0.13, 0.13, 0.44, 8, Color(0.80, 0.88, 0.86, 0.45), xf * Transform3D(Basis.IDENTITY, p))
		matte.add_cylinder_grounded(0.105, 0.105, 0.32, 8, liquid, xf * Transform3D(Basis.IDENTITY, p + Vector3(0.0, 0.03, 0.0)))
		matte.add_cylinder_grounded(0.135, 0.135, 0.05, 8, C_GOLD, xf * Transform3D(Basis.IDENTITY, p + Vector3(0.0, 0.44, 0.0)))


static func _plates_stack(matte: LowPolyBuilder, xf: Transform3D, pos: Vector3, count: int = 5) -> void:
	for i in range(count):
		matte.add_cylinder_grounded(0.17 - float(i) * 0.004, 0.15, 0.035, 10, C_CREAM if (i % 2 == 0) else C_CREAM_2, xf * Transform3D(Basis.IDENTITY, pos + Vector3(0.0, float(i) * 0.036, 0.0)))


static func _bread_round(matte: LowPolyBuilder, xf: Transform3D, pos: Vector3, r: float, thick: float, col: Color) -> void:
	matte.add_cylinder_grounded(r, r * 0.94, thick, 10, col, xf * Transform3D(Basis.IDENTITY, pos))
	matte.add_sphere(r * 0.9, 8, 4, col.lightened(0.06), Vector3(1.0, 0.22, 1.0), xf * Transform3D(Basis.IDENTITY, pos + Vector3(0.0, thick * 0.9, 0.0)))


static func _parasol(matte: LowPolyBuilder, metal: LowPolyBuilder, pos: Vector3, col: Color, radius: float, height: float = 2.45) -> void:
	var xf := Transform3D(Basis.IDENTITY, pos)
	# blue pedestal base (wooden-market parasol stand)
	matte.add_cylinder_grounded(0.20, 0.34, 0.16, 8, C_TEAL, xf)
	matte.add_cylinder_grounded(0.30, 0.30, 0.05, 8, C_TEAL_DARK, xf * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.16, 0.0)))
	metal.add_cylinder_grounded(0.045, 0.055, height, 8, C_STEEL_DARK, xf)
	# canopy: 8-sided cone + under-rim + gold finial
	matte.add_cone_centered(radius, 0.50, 8, col, xf * Transform3D(Basis.IDENTITY, Vector3(0.0, height + 0.21, 0.0)))
	matte.add_cylinder_grounded(radius * 0.94, radius * 0.985, 0.10, 8, col.darkened(0.18), xf * Transform3D(Basis.IDENTITY, Vector3(0.0, height - 0.29, 0.0)))
	for i in range(8):
		var a: float = float(i) / 8.0 * TAU + PI * 0.125
		var px: float = cos(a) * radius * 0.985
		var pz: float = sin(a) * radius * 0.985
		matte.add_tri_double(xf * Vector3(px - 0.14 * sin(a), height - 0.19, pz + 0.14 * cos(a)), xf * Vector3(px + 0.14 * sin(a), height - 0.19, pz - 0.14 * cos(a)), xf * Vector3(px, height - 0.40, pz), col.darkened(0.10))
	metal.add_sphere(0.075, 6, 4, C_GOLD, Vector3.ONE, xf * Transform3D(Basis.IDENTITY, Vector3(0.0, height + 0.50, 0.0)))


static func _leafy_tree(matte: LowPolyBuilder, pos: Vector3, height: float, canopy: float) -> void:
	var xf := Transform3D(Basis.IDENTITY, pos)
	matte.add_cylinder_grounded(0.13, 0.20, height * 0.58, 6, C_WOOD_DARK, xf)
	var cy: float = height * 0.74
	var blobs: Array = [
		[Vector3(0.0, 0.0, 0.0), 1.0], [Vector3(0.42, -0.10, 0.16), 0.72], [Vector3(-0.40, -0.06, 0.12), 0.70],
		[Vector3(0.08, -0.02, -0.40), 0.70], [Vector3(-0.10, 0.34, 0.05), 0.66], [Vector3(0.18, -0.24, 0.44), 0.58],
	]
	var cols: Array[Color] = [C_LEAF, C_LEAF_LIGHT, C_LEAF_DARK, C_LEAF, C_LEAF_LIGHT, C_LEAF_DARK]
	for i in range(blobs.size()):
		var b: Array = blobs[i]
		var off: Vector3 = b[0]
		var r: float = canopy * float(b[1])
		matte.add_sphere(r, 7, 5, cols[i % cols.size()], Vector3(1.0, 0.86, 1.0), xf * Transform3D(Basis.IDENTITY, Vector3(off.x * canopy, cy + off.y * canopy, off.z * canopy)))


static func _bread_rack(matte: LowPolyBuilder, pos: Vector3, rot_y: float, w: float = 1.3) -> void:
	var xf := Transform3D(Basis(Vector3.UP, rot_y), pos)
	for sx: float in [-1.0, 1.0]:
		_b(matte, xf, Vector3(0.08, 1.15, 0.52), Vector3(sx * w * 0.5, 0.0, 0.0), C_WOOD_DARK)
	for row in range(3):
		var ry: float = 0.34 + float(row) * 0.32
		_b(matte, xf, Vector3(w + 0.06, 0.05, 0.56), Vector3(0.0, ry, 0.0), C_WOOD_LIGHT, false)
		var n: int = maxi(2, int(w / 0.34))
		for i in range(n):
			var bx: float = -w * 0.5 + (float(i) + 0.5) * w / float(n)
			_bread_round(matte, xf, Vector3(bx, ry + 0.05, 0.02 * float((i + row) % 2)), 0.145, 0.07, C_BREAD if ((i + row) % 2 == 0) else C_BREAD.lightened(0.08))
	_b(matte, xf, Vector3(w + 0.14, 0.06, 0.62), Vector3(0.0, 1.13, 0.0), C_WOOD)


static func _chicken(matte: LowPolyBuilder, pos: Vector3, rot_y: float, sc: float = 1.0) -> void:
	var xf := Transform3D(Basis(Vector3.UP, rot_y).scaled(Vector3.ONE * sc), pos)
	var white: Color = Color("#F2EDE2")
	matte.add_sphere(0.20, 7, 5, white, Vector3(1.0, 0.86, 1.25), xf * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.24, 0.0)))
	matte.add_sphere(0.115, 7, 5, white, Vector3.ONE, xf * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.44, 0.20)))
	matte.add_cone_centered(0.035, 0.14, 5, C_GOLD, xf * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.0, 0.43, 0.34)))
	for k in range(3):
		var kx: float = (float(k) - 1.0) * 0.05
		matte.add_sphere(0.042, 5, 4, C_RED, Vector3(1.0, 1.25, 0.8), xf * Transform3D(Basis.IDENTITY, Vector3(kx, 0.55 + 0.02 * (1 if k == 1 else 0), 0.20 + (0.05 if k == 1 else 0.0))))
	matte.add_tri_double(xf * Vector3(-0.06, 0.30, -0.20), xf * Vector3(0.06, 0.30, -0.20), xf * Vector3(0.0, 0.56, -0.34), white)
	for sx: float in [-1.0, 1.0]:
		_b(matte, xf, Vector3(0.03, 0.16, 0.03), Vector3(sx * 0.07 + 0.03, 0.0, 0.0), C_GOLD)


static func _cat(matte: LowPolyBuilder, pos: Vector3, rot_y: float) -> void:
	var xf := Transform3D(Basis(Vector3.UP, rot_y), pos)
	var fur: Color = Color("#D98E3A")
	var dark: Color = Color("#7A4A22")
	matte.add_sphere(0.17, 7, 5, fur, Vector3(1.45, 0.72, 1.0), xf * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.14, 0.0)))
	matte.add_sphere(0.115, 7, 5, fur, Vector3(1.0, 0.92, 1.0), xf * Transform3D(Basis.IDENTITY, Vector3(0.22, 0.24, 0.06)))
	for sx: float in [-1.0, 1.0]:
		matte.add_cone_centered(0.045, 0.10, 4, dark, xf * Transform3D(Basis.IDENTITY, Vector3(0.22 + sx * 0.065, 0.36, 0.06)))
	for k in range(3):
		matte.add_torus(0.13 - float(k) * 0.012, 0.022, 4, 8, PI * 1.1, dark, xf * Transform3D(Basis.from_euler(Vector3(PI * 0.5, 0.0, 0.5)), Vector3(-0.20 - float(k) * 0.09, 0.16, 0.0)))


static func _queue_posts(matte: LowPolyBuilder, metal: LowPolyBuilder, p0: Vector3, p1: Vector3, count: int = 3) -> void:
	var posts: Array[Vector3] = []
	for i in range(count):
		var t: float = float(i) / float(maxi(1, count - 1))
		var p: Vector3 = p0.lerp(p1, t)
		posts.append(p)
		metal.add_cylinder_grounded(0.11, 0.16, 0.07, 8, C_GOLD, Transform3D(Basis.IDENTITY, p))
		metal.add_cylinder_grounded(0.035, 0.045, 0.92, 6, C_GOLD, Transform3D(Basis.IDENTITY, p + Vector3(0.0, 0.05, 0.0)))
		metal.add_sphere(0.075, 6, 4, C_GOLD_LIGHT, Vector3.ONE, Transform3D(Basis.IDENTITY, p + Vector3(0.0, 1.02, 0.0)))
	for i in range(posts.size() - 1):
		var a: Vector3 = posts[i] + Vector3(0.0, 0.88, 0.0)
		var b: Vector3 = posts[i + 1] + Vector3(0.0, 0.88, 0.0)
		var m: Vector3 = (a + b) * 0.5 + Vector3(0.0, -0.22, 0.0)
		matte.add_tube_quadratic(a, m, b, 12, 0.03, 5, C_RED)


static func _melon_cart(matte: LowPolyBuilder, metal: LowPolyBuilder, pos: Vector3, rot_y: float, col: Color) -> void:
	var xf := Transform3D(Basis(Vector3.UP, rot_y), pos)
	_b(matte, xf, Vector3(1.9, 0.55, 1.05), Vector3(0.0, 0.0, 0.0), col)
	_b(matte, xf, Vector3(2.0, 0.08, 1.15), Vector3(0.0, 0.55, 0.0), C_WOOD_LIGHT)
	for sx: float in [-1.0, 1.0]:
		var wb := Basis(Vector3.BACK, PI * 0.5)
		metal.add_cylinder_centered(0.34, 0.34, 0.10, 12, C_IRON, xf * Transform3D(wb, Vector3(sx * 0.62, 0.34, 0.55)))
		metal.add_cylinder_centered(0.34, 0.34, 0.10, 12, C_IRON, xf * Transform3D(wb, Vector3(sx * 0.62, 0.34, -0.55)))
	# handle
	metal.add_tube_quadratic(xf * Vector3(0.95, 0.50, -0.5), xf * Vector3(0.95, 0.50, 0.5), xf * Vector3(0.95, 0.50, -0.5), 2, 0.035, 5, C_IRON)
	for i in range(6):
		var fx: float = -0.70 + float(i % 3) * 0.58 + 0.1
		var fz2: float = -0.24 + float(i / 3) * 0.48
		matte.add_sphere(0.21, 7, 5, C_LEAF if (i % 2 == 0) else C_LEAF_DARK, Vector3(1.0, 0.94, 1.0), xf * Transform3D(Basis.IDENTITY, Vector3(fx, 0.80, fz2)))


## Market stall: counter + posts + striped awning + goods + optional sign. Local +z = customer side.
static func _stall(world: Node, root: Node3D, matte: LowPolyBuilder, metal: LowPolyBuilder, glass: LowPolyBuilder, pos: Vector3, rot_y: float, w: float, d: float, th: Dictionary, kind: int, sign_title: String = "", sign_sub: String = "", y: float = 0.0) -> void:
	var xf := Transform3D(Basis(Vector3.UP, rot_y), Vector3(pos.x, y, pos.z))
	var body: Color = th["stall_body"]
	var h_back: float = 2.45
	var h_front: float = 2.02
	var front_z: float = d * 0.5
	var counter_z: float = front_z - 0.36
	# counter body, stripe, top
	_b(matte, xf, Vector3(w, 0.86, 0.64), Vector3(0.0, 0.0, counter_z), body)
	_b(matte, xf, Vector3(w + 0.03, 0.16, 0.66), Vector3(0.0, 0.34, counter_z), body.darkened(0.24), false)
	_b(matte, xf, Vector3(w + 0.16, 0.09, 0.78), Vector3(0.0, 0.86, counter_z), C_WOOD_LIGHT)
	# vertical planks on the customer face
	var planks: int = maxi(3, int(w / 0.44))
	for i in range(planks):
		var px: float = -w * 0.5 + (float(i) + 0.5) * w / float(planks)
		_b(matte, xf, Vector3(0.045, 0.80, 0.03), Vector3(px, 0.04, counter_z + 0.33), body.darkened(0.40))
	# corner posts + back shelf
	for sx: float in [-1.0, 1.0]:
		metal.add_cylinder_grounded(0.05, 0.05, h_back, 6, C_WOOD_DARK, xf * Transform3D(Basis.IDENTITY, Vector3(sx * (w * 0.5 - 0.06), 0.0, -d * 0.5 + 0.07)))
		b_cyl_metal(metal, xf, Vector3(sx * (w * 0.5 - 0.06), 0.0, front_z - 0.10), h_front)
	_b(matte, xf, Vector3(w, 1.72, 0.07), Vector3(0.0, 0.0, -d * 0.5 + 0.04), C_WOOD_DARK)
	for row in range(2):
		var sy: float = 0.82 + float(row) * 0.52
		_b(matte, xf, Vector3(w - 0.08, 0.06, 0.34), Vector3(0.0, sy, -d * 0.5 + 0.22), C_WOOD_LIGHT)
		# shelf goods: jars of pickles / tins
		var n_j: int = maxi(2, int((w - 0.2) / 0.36))
		for i in range(n_j):
			var jx: float = -w * 0.5 + 0.24 + float(i) * (w - 0.48) / maxf(1.0, float(n_j - 1))
			var jcol: Color = [C_CLAY, C_GOLD, C_RED, C_LEAF, C_ORANGE][(i + row) % 5]
			matte.add_cylinder_grounded(0.085, 0.085, 0.24, 7, jcol, xf * Transform3D(Basis.IDENTITY, Vector3(jx, sy + 0.06, -d * 0.5 + 0.24)))
	# awning
	var slope: float = atan2(h_back - h_front, d + 0.25)
	var aw_w_total: float = w + 0.55
	var n_s: int = maxi(4, int(round(aw_w_total / 0.44)))
	var sw: float = aw_w_total / float(n_s)
	var aw_d: float = d + 0.55
	var aw_y: float = (h_back + h_front) * 0.5 + 0.08
	var tilt := Basis(Vector3.RIGHT, slope)
	for i in range(n_s):
		var scol: Color = th["awn_a"] if (i % 2 == 0) else th["awn_b"]
		var sx2: float = -aw_w_total * 0.5 + (float(i) + 0.5) * sw
		matte.add_box_centered(Vector3(sw, 0.055, aw_d), scol, xf * Transform3D(tilt, Vector3(sx2, aw_y, 0.06)))
		var edge: Vector3 = Vector3(sx2, aw_y, 0.06) + tilt * Vector3(0.0, 0.0, aw_d * 0.5)
		matte.add_tri_double(xf * (edge + Vector3(-sw * 0.5, 0.0, 0.0)), xf * (edge + Vector3(sw * 0.5, 0.0, 0.0)), xf * (edge + Vector3(0.0, -0.20, 0.0)), scol)
	# goods on the counter (top at y = 0.95)
	var top_y: float = 0.95
	match kind:
		0:
			_basket(matte, xf, Vector3(-w * 0.27, top_y, counter_z - 0.02), 0.30, C_WOOD, C_PRODUCE, 1)
			_basket(matte, xf, Vector3(0.0, top_y, counter_z + 0.02), 0.30, C_WOOD, C_ORANGE, 2)
			_basket(matte, xf, Vector3(w * 0.27, top_y, counter_z - 0.02), 0.30, C_WOOD, C_CABBAGE, 3)
		1:
			_b(matte, xf, Vector3(w * 0.62, 0.05, 0.52), Vector3(-0.02, top_y, counter_z), C_WOOD, false)
			_bread_round(matte, xf, Vector3(-w * 0.24, top_y + 0.05, counter_z), 0.20, 0.07, C_BREAD)
			if w > 1.6:
				_bread_round(matte, xf, Vector3(w * 0.22, top_y + 0.05, counter_z), 0.20, 0.07, C_BREAD.lightened(0.06))
				_bread_round(matte, xf, Vector3(0.0, top_y + 0.0, counter_z), 0.19, 0.07, C_BREAD.lightened(0.03))
			_bread_round(matte, xf, Vector3(-w * 0.24, top_y + 0.12, counter_z), 0.18, 0.07, C_BREAD.lightened(0.09))
		2:
			_fuel_jars(glass, matte, xf, Vector3(-w * 0.18, top_y, counter_z), C_ORANGE, 3)
			_plates_stack(matte, xf, Vector3(w * 0.28, top_y, counter_z), 4)
			# cane bundle
			for k in range(3):
				metal.add_cylinder_grounded(0.028, 0.028, 0.95, 6, Color("#9CA84E"), xf * Transform3D(Basis(Vector3.RIGHT, 0.18 + 0.1 * float(k % 2)), Vector3(w * 0.33 + 0.07 * float(k), top_y, counter_z - 0.2)))
		3:
			_plates_stack(matte, xf, Vector3(-w * 0.22, top_y, counter_z), 5)
			_plates_stack(matte, xf, Vector3(w * 0.22, top_y, counter_z), 4)
			_basket(matte, xf, Vector3(0.0, top_y, counter_z - 0.02), 0.28, C_WOOD, C_LEMON, 4)
	if not sign_title.is_empty():
		var sw2: float = maxf(1.5, minf(2.6, w * 0.72))
		_sign(root, matte, xf * Vector3(0.0, h_back + 0.50, -d * 0.5 + 0.12), Vector2(sw2, 0.56), rot_y, sign_title, sign_sub, 62, 28, false)


static func b_cyl_metal(metal: LowPolyBuilder, xf: Transform3D, pos: Vector3, height: float) -> void:
	metal.add_cylinder_grounded(0.05, 0.05, height, 6, C_WOOD_DARK, xf * Transform3D(Basis.IDENTITY, pos))


static func _planter(matte: LowPolyBuilder, pos: Vector3, rot_y: float, w: float, col: Color, flower: Color) -> void:
	var xf := Transform3D(Basis(Vector3.UP, rot_y), pos)
	_b(matte, xf, Vector3(w, 0.52, 0.52), Vector3(0.0, 0.0, 0.0), col)
	_b(matte, xf, Vector3(w + 0.08, 0.09, 0.60), Vector3(0.0, 0.52, 0.0), col.lightened(0.16), false)
	_b(matte, xf, Vector3(w - 0.12, 0.06, 0.40), Vector3(0.0, 0.58, 0.0), C_WOOD_DARK, false)
	var n: int = maxi(2, int(w / 0.42))
	for i in range(n):
		var px: float = -w * 0.5 + (float(i) + 0.5) * w / float(n)
		var r: float = 0.20 + 0.05 * float(i % 2)
		matte.add_sphere(r, 6, 4, C_LEAF if (i % 2 == 0) else C_LEAF_LIGHT, Vector3(1.0, 0.95, 1.0), xf * Transform3D(Basis.IDENTITY, Vector3(px, 0.72 + r * 0.5, 0.0)))
		for k in range(2):
			matte.add_sphere(0.055, 5, 4, flower if (k == 0) else C_CREAM, Vector3.ONE, xf * Transform3D(Basis.IDENTITY, Vector3(px + 0.10 * float(k * 2 - 1), 0.96 + 0.06 * float(k), 0.10 * float(k * 2 - 1))))


static func _sidewalk_strip(world: Node, root: Node3D, layout: Dictionary, th: Dictionary, fx: float, fz: float) -> void:
	# stone sidewalk laid on the ground OUTSIDE the play bounds (front and right edges)
	var bmin: Vector2 = layout["bounds_min_xz"]
	var bmax: Vector2 = layout["bounds_max_xz"]
	var tex: Texture2D = world._get_pave_tex("sidewalk_%s" % th["sidewalk"].to_html(false), th["sidewalk"], th["side_line"])
	var x0: float = bmin.x - 3.2
	var x1: float = fx + 4.8
	var z0: float = bmax.y + 0.30
	var z1: float = fz + 2.7
	_floor_quad(root, Vector3((x0 + x1) * 0.5, 0.0, (z0 + z1) * 0.5), Vector2(x1 - x0, z1 - z0), 0.0, tex, Vector2((x1 - x0) / 3.0, (z1 - z0) / 3.0), 0.0042)
	var rx0: float = bmax.x + 0.30
	var rx1: float = fx + 2.7
	var rz0: float = bmin.y - 0.5
	var rz1: float = z0
	_floor_quad(root, Vector3((rx0 + rx1) * 0.5, 0.0, (rz0 + rz1) * 0.5), Vector2(rx1 - rx0, rz1 - rz0), 0.0, tex, Vector2((rx1 - rx0) / 3.0, (rz1 - rz0) / 3.0), 0.0042)
	# curb lines
	var curb_mat: Texture2D = world._get_pave_tex("curb_%s" % C_CURB.to_html(false), C_CURB, th["side_line"])
	_floor_quad(root, Vector3((x0 + x1) * 0.5, 0.0, z0 + 0.09), Vector2(x1 - x0, 0.20), 0.0, curb_mat, Vector2((x1 - x0) / 3.0, 0.1), 0.0046)
	_floor_quad(root, Vector3(rx0 + 0.09, 0.0, (rz0 + rz1) * 0.5), Vector2(0.20, rz1 - rz0), 0.0, curb_mat, Vector2(0.1, (rz1 - rz0) / 3.0), 0.0046)



# ============================================================================
# STAGE FRAMES
# ============================================================================

static func _front_row(world: Node, root: Node3D, matte: LowPolyBuilder, metal: LowPolyBuilder, layout: Dictionary, th: Dictionary, fx: float, fz: float, s: int, titles: Array) -> void:
	## Row of neighbour facades behind the front low wall; their camera-facing side is fully dressed.
	var bmin: Vector2 = layout["bounds_min_xz"]
	var x0: float = bmin.x - 3.4
	var x1: float = fx + 4.1
	var total: float = x1 - x0
	var ratios: Array[float] = [0.30, 0.40, 0.30]
	var heights: Array[float] = [4.5, 5.15, 4.35]
	var walls: Array = [[th["wall_a"], th["wall_a_lt"]], [th["wall_b"], th["wall_b_lt"]], [th["wall_c"], th["wall_c_lt"]]]
	var cur: float = x0
	for i in range(3):
		var w: float = total * ratios[i]
		var cx: float = cur + w * 0.5
		var h: float = heights[i]
		var opts: Dictionary = {"windows": 3 if w > 5.2 else 2, "win_y": h * 0.47}
		if i != 1:
			opts["door_u"] = -w * 0.30 if i == 0 else w * 0.28
			opts["door_col"] = th["door"]
		opts["sign"] = {
			"u": 0.0, "y": h - 0.95, "title": str(titles[i]), "sub": "",
			"size": Vector2(minf(3.0, w * 0.52), 0.74), "px": 78, "spx": 30, "warm": (i == 1),
		}
		if i == 0:
			opts["awning"] = {"u": float(opts["door_u"]), "y": 2.55, "w": 2.3, "cols": [th["awn_a"], th["awn_b"]]}
		if i == 2:
			opts["ac"] = [w * 0.30]
			opts["ac_y"] = h * 0.44
		_backdrop(world, root, matte, metal, Vector3(cx, 0.0, fz + 2.6), 0.0, w + 0.04, h, 2.0,
			walls[i][0], walls[i][1], [th["dado_a"], th["dado_b"], th["dado_c"]], s * 31 + i * 7, opts)
		cur += w


static func _right_row(world: Node, root: Node3D, matte: LowPolyBuilder, metal: LowPolyBuilder, layout: Dictionary, th: Dictionary, fx: float, fz: float, s: int, opts: Dictionary) -> void:
	var bmin: Vector2 = layout["bounds_min_xz"]
	var z0: float = bmin.y - 0.6
	var z1: float = fz + 4.6
	var w: float = z1 - z0
	var zc: float = (z0 + z1) * 0.5
	_backdrop(world, root, matte, metal, Vector3(fx + 3.1, 0.0, zc), PI * 0.5, w, float(opts.get("h", 4.7)), 2.0,
		th["wall_b"], th["wall_b_lt"], [th["dado_a"], th["dado_b"], th["dado_c"]], s * 17 + 5, opts)


static func _corner_pillar(matte: LowPolyBuilder, pos: Vector3, h: float, col: Color, cap_col: Color) -> void:
	matte.add_box_grounded(Vector3(0.60, h, 0.60), col, Transform3D(Basis.IDENTITY, pos))
	matte.add_box_grounded(Vector3(0.74, 0.14, 0.74), cap_col, Transform3D(Basis.IDENTITY, pos + Vector3(0.0, h, 0.0)))
	matte.add_box_grounded(Vector3(0.68, 0.10, 0.68), cap_col, Transform3D(Basis.IDENTITY, pos + Vector3(0.0, h * 0.55, 0.0)))
	matte.add_box_grounded(Vector3(0.68, 0.20, 0.68), col.darkened(0.12), Transform3D(Basis.IDENTITY, pos))


# ---------------------------------------------------------------- ALLEY (1-2)

static func _alley_frame(world: Node, root: Node3D, matte: LowPolyBuilder, metal: LowPolyBuilder, glass: LowPolyBuilder, layout: Dictionary, s: int, th: Dictionary, fx: float, fz: float, gap_z0: float, gap_z1: float) -> void:
	var bmin: Vector2 = layout["bounds_min_xz"]
	var bmax: Vector2 = layout["bounds_max_xz"]
	_sidewalk_strip(world, root, layout, th, fx, fz)

	var wall_col: Color = th["wall_c"]
	var cap_col: Color = th["cap"]
	var z_back: float = bmin.y - 0.55
	var dado: Dictionary = {"world": world, "root": root, "h": 0.80, "tex": world._get_tile_tex("dado_%d_%s" % [s, th["dado_b"].to_html(false)], th["dado_a"], th["dado_b"], th["dado_c"], 8)}

	# ---- RIGHT low cutaway wall with a gate gap at the customer street entry
	_wall_run(matte, Vector3(fx, 0.0, z_back), Vector3(fx, 0.0, gap_z0), 1.25, wall_col, cap_col, 0.0, -1.0, 1.0, th["door"], dado)
	_wall_run(matte, Vector3(fx, 0.0, gap_z1), Vector3(fx, 0.0, fz + 0.20), 1.25, wall_col, cap_col, 0.0, -1.0, 1.0, th["door"], dado)
	world._add_lantern_post(matte, metal, Vector3(fx, 0.0, gap_z0), 2.7)
	world._add_lantern_post(matte, metal, Vector3(fx, 0.0, gap_z1), 2.7)
	world._add_string_lights(matte, Vector3(fx, 2.5, gap_z0), Vector3(fx, 2.5, gap_z1), 0.35, 7)
	_corner_pillar(matte, Vector3(fx, 0.0, fz), 2.7, wall_col, cap_col)
	world._add_string_lights(matte, Vector3(fx, 2.4, gap_z1), Vector3(fx, 2.45, fz), 0.35, 6)

	# props in the strip between the right wall and the right facade
	_leafy_tree(matte, Vector3(fx + 1.35, 0.0, z_back + 1.35), 3.9, 0.95)
	_parasol(matte, metal, Vector3(fx + 1.15, 0.0, -4.15), th["parasol_a"], 1.42)
	_crate(matte, Vector3(fx + 0.62, 0.0, -2.30), Vector3(0.95, 0.72, 0.78), 0.12, C_WOOD_LIGHT, C_ORANGE)
	_crate(matte, Vector3(fx + 0.70, 0.76, -2.26), Vector3(0.82, 0.62, 0.70), -0.18, C_WOOD, C_LEMON)
	_jars(matte, Vector3(fx + 1.55, 0.0, -5.95), PI * 0.5, 3, C_CLAY, 1.0)
	_sack_pile(matte, Vector3(fx + 1.15, 0.0, -0.55), 0.4, 3)
	_parasol(matte, metal, Vector3(fx + 1.15, 0.0, 5.45), th["parasol_b"], 1.32)
	_crate(matte, Vector3(fx + 0.60, 0.0, 6.6), Vector3(0.95, 0.70, 0.78), 0.2, C_WOOD, C_PRODUCE)
	world._add_palm_tree(matte, Vector3(fx + 1.62, 0.0, fz + 1.45), 0.86, 0.5)

	# right backdrop facade removed: at the far right the camera passes over it (blank roof)

	# ---- FRONT low cutaway wall with an alley opening left of centre
	var p0 := Vector3(bmin.x - 3.4, 0.0, fz)
	var p1 := Vector3(fx, 0.0, fz)
	var mid_x: float = (p0.x + p1.x) * 0.5
	_wall_run(matte, p0, p1, 1.25, wall_col, cap_col, 0.0, -2.4 - mid_x, 2.1, th["door"], dado)
	_wall_posters(root, matte, p0, p1, 1.25, -2.4 - mid_x, 2.1, ["فول وطعمية", "عيش بلدي", "عصير قصب", "خضار وفاكهة"])
	world._add_lantern_post(matte, metal, Vector3(-3.48, 0.0, fz), 2.35)
	world._add_lantern_post(matte, metal, Vector3(-1.32, 0.0, fz), 2.35)

	# props in the front strip (between the front wall and the front facades)
	_jars(matte, Vector3(bmin.x - 1.6, 0.0, fz + 1.25), 0.0, 3, C_CLAY, 1.05)
	_crate(matte, Vector3(bmin.x + 0.0, 0.0, fz + 1.55), Vector3(0.95, 0.72, 0.78), 0.10, C_WOOD_LIGHT, C_CABBAGE)
	_crate(matte, Vector3(bmin.x + 0.05, 0.76, fz + 1.58), Vector3(0.84, 0.62, 0.70), -0.15, C_WOOD, C_PRODUCE)
	_leafy_tree(matte, Vector3(bmin.x + 1.75, 0.0, fz + 1.25), 3.6, 0.86)
	_sack_pile(matte, Vector3(bmin.x + 3.15, 0.0, fz + 1.20), 0.0, 4)
	_stall(world, root, matte, metal, glass, Vector3(bmax.x - 5.85, 0.0, fz + 1.55), 0.0, 2.8, 1.35, th, 3, "فول وطعمية", "")
	_basket_ground(matte, Vector3(bmax.x - 3.65, 0.0, fz + 1.05), 0.3, 0.34, C_ORANGE, 5)
	world._add_plant(matte, Vector3(bmax.x - 2.95, 0.0, fz + 0.80), 1.15)
	_jars(matte, Vector3(bmax.x - 1.75, 0.0, fz + 1.40), 0.0, 2, C_CLAY_DARK, 0.95)
	_crate(matte, Vector3(bmax.x - 0.65, 0.0, fz + 1.55), Vector3(0.95, 0.74, 0.78), 0.2, C_WOOD_LIGHT, C_LEMON)
	_chicken(matte, Vector3(bmax.x - 4.35, 0.0, fz + 0.62), 0.7, 1.0)
	_cat(matte, Vector3(bmax.x - 6.2, 0.0, fz + 0.66), 2.6)

	# front facades removed: on the camera side they occlude the low wall and the field edge

	# ---- LEFT low wall filling the gap in front of the existing left building
	var lx: float = bmin.x - 1.15
	var left_start: float = 4.62 if s <= 1 else 5.88
	_wall_run(matte, Vector3(lx, 0.0, left_start), Vector3(lx, 0.0, fz + 0.15), 1.3, th["wall_a"], cap_col)
	_jars(matte, Vector3(lx - 0.72, 0.0, left_start + 1.0), 0.0, 2, C_CLAY, 1.0)
	_crate(matte, Vector3(lx - 0.70, 0.0, left_start + 2.05), Vector3(0.92, 0.70, 0.76), 0.2, C_WOOD, C_PRODUCE)
	world._add_plant(matte, Vector3(lx - 0.62, 0.0, fz - 0.35), 1.1)


# ---------------------------------------------------------------- SHOP STREET (3-4)

static func _shop_frame(world: Node, root: Node3D, matte: LowPolyBuilder, metal: LowPolyBuilder, glass: LowPolyBuilder, layout: Dictionary, s: int, th: Dictionary, fx: float, fz: float, gap_z0: float, gap_z1: float) -> void:
	var bmin: Vector2 = layout["bounds_min_xz"]
	var bmax: Vector2 = layout["bounds_max_xz"]
	_sidewalk_strip(world, root, layout, th, fx, fz)

	var wall_col: Color = th["wall_c"]
	var cap_col: Color = th["cap"]
	var z_back: float = bmin.y - 0.55
	var dado: Dictionary = {"world": world, "root": root, "h": 0.82, "tex": world._get_tile_tex("dado_%d_%s" % [s, th["dado_b"].to_html(false)], th["dado_a"], th["dado_b"], th["dado_c"], 8)}

	_wall_run(matte, Vector3(fx, 0.0, z_back), Vector3(fx, 0.0, gap_z0), 1.3, wall_col, cap_col, 0.0, -1.0, 1.0, th["door"], dado)
	_wall_run(matte, Vector3(fx, 0.0, gap_z1), Vector3(fx, 0.0, fz + 0.20), 1.3, wall_col, cap_col, 0.0, -1.0, 1.0, th["door"], dado)
	world._add_lantern_post(matte, metal, Vector3(fx, 0.0, gap_z0), 2.75)
	world._add_lantern_post(matte, metal, Vector3(fx, 0.0, gap_z1), 2.75)
	world._add_string_lights(matte, Vector3(fx, 2.55, gap_z0), Vector3(fx, 2.55, gap_z1), 0.35, 7)
	_corner_pillar(matte, Vector3(fx, 0.0, fz), 2.75, wall_col, cap_col)
	world._add_string_lights(matte, Vector3(fx, 2.45, gap_z1), Vector3(fx, 2.5, fz), 0.35, 6)

	# strip between right wall and right facade
	_bread_rack(matte, Vector3(fx + 1.1, 0.0, -6.55), 0.0, 1.35)
	_crate(matte, Vector3(fx + 1.15, 0.0, -4.9), Vector3(0.95, 0.72, 0.78), 0.1, C_WOOD_LIGHT, C_ORANGE)
	_leafy_tree(matte, Vector3(fx + 1.35, 0.0, -3.35), 3.7, 0.9)
	_parasol(matte, metal, Vector3(fx + 1.15, 0.0, -1.35), th["awn_b"], 1.38)
	_planter(matte, Vector3(fx + 0.95, 0.0, 0.25), PI * 0.5, 1.6, C_WOOD, C_PRODUCE)
	_crate(matte, Vector3(fx + 0.65, 0.0, 5.35), Vector3(0.95, 0.72, 0.78), 0.1, C_WOOD, C_CABBAGE)
	_crate(matte, Vector3(fx + 0.70, 0.76, 5.38), Vector3(0.84, 0.62, 0.70), -0.12, C_WOOD_LIGHT, C_LEMON)
	world._add_palm_tree(matte, Vector3(fx + 1.62, 0.0, fz + 1.45), 0.86, 0.4)
	_parasol(matte, metal, Vector3(fx + 1.2, 0.0, 6.75), th["parasol_b"], 1.25)

	# right backdrop facade removed: at the far right the camera passes over it (blank roof)

	# FRONT low wall with an opening
	var p0 := Vector3(bmin.x - 3.4, 0.0, fz)
	var p1 := Vector3(fx, 0.0, fz)
	var mid_x: float = (p0.x + p1.x) * 0.5
	_wall_run(matte, p0, p1, 1.3, wall_col, cap_col, 0.0, -2.4 - mid_x, 2.1, th["door"], dado)
	_wall_posters(root, matte, p0, p1, 1.3, -2.4 - mid_x, 2.1, ["مخبز الحي", "فول وطعمية", "عصير قصب", "حلواني"])
	world._add_lantern_post(matte, metal, Vector3(-3.48, 0.0, fz), 2.35)
	world._add_lantern_post(matte, metal, Vector3(-1.32, 0.0, fz), 2.35)

	# front strip
	_planter(matte, Vector3(bmin.x - 1.9, 0.0, fz + 1.35), 0.0, 2.0, C_WOOD, C_PRODUCE)
	_bread_rack(matte, Vector3(bmin.x + 0.35, 0.0, fz + 1.3), 0.15, 1.4)
	_leafy_tree(matte, Vector3(bmin.x + 2.1, 0.0, fz + 1.25), 3.6, 0.86)
	_crate(matte, Vector3(bmin.x + 3.5, 0.0, fz + 1.5), Vector3(0.95, 0.72, 0.78), 0.1, C_WOOD_LIGHT, C_PRODUCE)
	_sack_pile(matte, Vector3(bmax.x - 6.0, 0.0, fz + 1.2), 0.0, 3)
	_stall(world, root, matte, metal, glass, Vector3(bmax.x - 4.4, 0.0, fz + 1.55), 0.0, 2.9, 1.35, th, 1, "عيش بلدي", "")
	_basket_ground(matte, Vector3(bmax.x - 2.2, 0.0, fz + 1.0), 0.4, 0.34, C_LEMON, 6)
	world._add_plant(matte, Vector3(bmax.x - 1.55, 0.0, fz + 0.8), 1.15)
	_jars(matte, Vector3(bmax.x - 0.5, 0.0, fz + 1.35), 0.0, 2, C_CLAY, 0.95)
	_chicken(matte, Vector3(bmax.x - 5.3, 0.0, fz + 0.62), -0.6, 1.0)
	_basket_ground(matte, Vector3(bmax.x - 0.15 + 0.0, 0.0, fz + 0.7), 0.0, 0.30, C_PRODUCE, 2)

	# front facades removed: on the camera side they occlude the low wall and the field edge

	var lx: float = bmin.x - 1.15
	var left_start: float = 4.35 if s <= 3 else 5.62
	_wall_run(matte, Vector3(lx, 0.0, left_start), Vector3(lx, 0.0, fz + 0.15), 1.3, th["wall_a"], cap_col)
	_jars(matte, Vector3(lx - 0.72, 0.0, left_start + 1.0), 0.0, 2, C_CLAY, 1.0)
	_crate(matte, Vector3(lx - 0.70, 0.0, left_start + 2.05), Vector3(0.92, 0.70, 0.76), 0.2, C_WOOD, C_PRODUCE)
	world._add_plant(matte, Vector3(lx - 0.62, 0.0, fz - 0.35), 1.1)


# ---------------------------------------------------------------- HALL / TERRACE (5-10)

static func _hall_frame(world: Node, root: Node3D, matte: LowPolyBuilder, metal: LowPolyBuilder, glass: LowPolyBuilder, layout: Dictionary, s: int, th: Dictionary, fx: float, fz: float, gap_z0: float, gap_z1: float) -> void:
	var bmin: Vector2 = layout["bounds_min_xz"]
	var bmax: Vector2 = layout["bounds_max_xz"]
	_sidewalk_strip(world, root, layout, th, fx, fz)

	var wall_col: Color = th["wall_a"]
	var cap_col: Color = th["cap"]
	var z_back: float = bmin.y - 0.55
	var dado: Dictionary = {"world": world, "root": root, "h": 0.86, "tex": world._get_tile_tex("dado_%d_%s" % [s, th["dado_b"].to_html(false)], th["dado_a"], th["dado_b"], th["dado_c"], 8)}

	_wall_run(matte, Vector3(fx, 0.0, z_back), Vector3(fx, 0.0, gap_z0), 1.38, wall_col, cap_col, 0.0, -1.0, 1.0, th["door"], dado)
	_wall_run(matte, Vector3(fx, 0.0, gap_z1), Vector3(fx, 0.0, fz + 0.20), 1.38, wall_col, cap_col, 0.0, -1.0, 1.0, th["door"], dado)
	world._add_lantern_post(matte, metal, Vector3(fx, 0.0, gap_z0), 2.8)
	world._add_lantern_post(matte, metal, Vector3(fx, 0.0, gap_z1), 2.8)
	world._add_string_lights(matte, Vector3(fx, 2.6, gap_z0), Vector3(fx, 2.6, gap_z1), 0.35, 8)
	_corner_pillar(matte, Vector3(fx, 0.0, fz), 2.8, wall_col, cap_col)
	world._add_string_lights(matte, Vector3(fx, 2.5, gap_z1), Vector3(fx, 2.55, fz), 0.35, 6)

	# right strip: terrace with parasols, fruit stall, palm, crates (seen above the low wall)
	_leafy_tree(matte, Vector3(fx + 1.35, 0.0, z_back + 1.45), 3.8, 0.95)
	_stall(world, root, matte, metal, glass, Vector3(fx + 1.15, 0.0, -4.55), PI * 0.5, 2.6, 1.35, th, 0, "")
	_parasol(matte, metal, Vector3(fx + 1.15, 0.0, -2.05), th["parasol_b"], 1.42)
	_crate(matte, Vector3(fx + 0.72, 0.0, -0.45), Vector3(0.95, 0.74, 0.78), 0.12, C_WOOD_LIGHT, C_PRODUCE)
	_crate(matte, Vector3(fx + 0.78, 0.78, -0.42), Vector3(0.84, 0.62, 0.70), -0.15, C_WOOD, C_ORANGE)
	_jars(matte, Vector3(fx + 1.6, 0.0, 0.25), PI * 0.5, 3, C_CLAY, 1.0)
	# beyond the gate gap
	var after_z: float = gap_z1 + 1.0
	_parasol(matte, metal, Vector3(fx + 1.15, 0.0, minf(after_z + 0.3, fz - 0.4)), th["parasol_a"], 1.3)
	_crate(matte, Vector3(fx + 0.65, 0.0, minf(after_z + 1.85, fz + 0.55)), Vector3(0.95, 0.72, 0.78), 0.1, C_WOOD, C_CABBAGE)
	world._add_palm_tree(matte, Vector3(fx + 1.60, 0.0, fz + 1.5), 0.95, 0.35)

	# right backdrop facade removed: at the far right the camera passes over it (blank roof)

	# FRONT low wall with the main entrance opening in the middle
	var p0 := Vector3(bmin.x - 3.4, 0.0, fz)
	var p1 := Vector3(fx, 0.0, fz)
	_wall_run(matte, p0, p1, 1.38, wall_col, cap_col, 0.0, 0.35 - (p0.x + p1.x) * 0.5, 2.4, th["door"], dado)
	_wall_posters(root, matte, p0, p1, 1.38, 0.35 - (p0.x + p1.x) * 0.5, 2.4, ["أهلاً بكم", "فول وطعمية", "عصير قصب", "خضار وفاكهة"])
	world._add_lantern_post(matte, metal, Vector3(-0.85, 0.0, fz), 2.4)
	world._add_lantern_post(matte, metal, Vector3(1.55, 0.0, fz), 2.4)

	# front strip: terrace garden
	_planter(matte, Vector3(bmin.x - 1.9, 0.0, fz + 1.35), 0.0, 2.4, C_WOOD, C_PRODUCE)
	world._add_palm_tree(matte, Vector3(bmin.x + 0.45, 0.0, fz + 1.35), 0.95, 0.2)
	_jars(matte, Vector3(bmin.x + 1.75, 0.0, fz + 1.2), 0.0, 3, C_CLAY, 1.05)
	_sack_pile(matte, Vector3(bmin.x + 3.35, 0.0, fz + 1.15), 0.0, 3)
	_stall(world, root, matte, metal, glass, Vector3(bmax.x - 5.6, 0.0, fz + 1.6), 0.0, 2.9, 1.35, th, (1 if s % 2 == 0 else 3), ("عيش بلدي" if s % 2 == 0 else "فول وطعمية"), "")
	_basket_ground(matte, Vector3(bmax.x - 3.45, 0.0, fz + 1.05), 0.3, 0.34, C_ORANGE, 5)
	world._add_plant(matte, Vector3(bmax.x - 2.75, 0.0, fz + 0.80), 1.15)
	_planter(matte, Vector3(bmax.x - 1.55, 0.0, fz + 1.25), 0.0, 1.7, C_WOOD, C_LEMON)
	_crate(matte, Vector3(bmax.x - 0.35, 0.0, fz + 1.45), Vector3(0.95, 0.74, 0.78), 0.2, C_WOOD_LIGHT, C_LEMON)
	_cat(matte, Vector3(bmax.x - 4.25, 0.0, fz + 0.64), 2.8)
	_chicken(matte, Vector3(bmax.x - 6.55, 0.0, fz + 0.66), 0.9, 1.0)

	# front facades removed: on the camera side they occlude the low wall and the field edge
