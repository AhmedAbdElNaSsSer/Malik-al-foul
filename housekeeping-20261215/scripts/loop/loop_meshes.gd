extends RefCounted
## Shared flat-shaded low-poly mesh and material builders for the Loop module.
## Colors and proportions follow D:\game\design\specs.md and design\src\lib.js.

# Palette (specs.md section 4 & design/src/lib.js)
const COL_CART_TEAL := Color("#2E7A74")
const COL_CART_TEAL_DARK := Color("#1F4F4C")
const COL_CART_CREAM := Color("#EFE2C4")
const COL_CART_RED := Color("#B8402F")
const COL_COPPER := Color("#B5703A")
const COL_COPPER_DARK := Color("#8A4F26")
const COL_COPPER_LIGHT := Color("#D08F55")
const COL_STEEL := Color("#9AA1A3")
const COL_STEEL_DARK := Color("#5E676B")
const COL_WOOD := Color("#8A5A34")
const COL_WOOD_DARK := Color("#5E3C22")
const COL_OVEN_BRICK := Color("#B96B48")
const COL_OVEN_CLAY := Color("#C98A5B")
const COL_OVEN_DARK := Color("#35241C")
const COL_OVEN_EMBER := Color("#DF7B34")

const COL_BREAD := Color("#D9A75E")
const COL_BREAD_TOP := Color("#E8BF78")
const COL_BREAD_EDGE := Color("#B7833F")
const COL_FUL := Color("#7A5230")
const COL_TAAMEYA := Color("#6B7A2E")
const COL_TAAMEYA_CRUST := Color("#8B622C")
const COL_TOMATO := Color("#C8402F")

const COL_GOLD := Color("#E0B23A")
const COL_SIGN_YELLOW := Color("#F2D27A")

const COL_NOTE := Color("#C9B77A")
const COL_NOTE_ALT := Color("#D6C68C")
const COL_NOTE_BAND := Color("#8E6A3C")

const COL_SKIN_LIGHT := Color("#C99066")
const COL_NOSE := Color("#A86E46")
const COL_EYE := Color("#1E1814")
const COL_HAIR_EFFENDI := Color("#2A211C")
const COL_SHIRT := Color("#DCE6EA")
const COL_TROUSER := Color("#3B4350")
const COL_TIE := Color("#8E2F2A")
const COL_BELT := Color("#2A221C")
const COL_SHOE := Color("#3A2A22")
const COL_GLASSES := Color("#2A221C")

const COL_STEAM := Color("#EFE8D8")
const COL_TRASH_BODY := Color("#4C6268")
const COL_TRASH_DARK := Color("#324146")

const COL_GUIDE_BRIGHT := Color("#38F24C")
const COL_GUIDE_SHAFT := Color("#B4FF3B")
const COL_GUIDE_TRIM := Color("#165B28")

# Character variant palette (design/04-characters.png & plan.md)
const COL_KID_SHIRT := Color("#EFE2C4")
const COL_KID_SHORTS := Color("#253650")
const COL_KID_BAG := Color("#B8402F")
const COL_CAP_DARK := Color("#23201E")
const COL_SOCK_WHITE := Color("#F2EFE6")

const COL_ROBE_DARK := Color("#352C31")
const COL_SHAWL_PURPLE := Color("#5C4962")
const COL_TARHA_BLACK := Color("#1E1B1E")
const COL_GLASSES_GOLD := Color("#D8A63C")

const COL_TUK_TEAL := Color("#2E7A74")
const COL_TUK_MUSTARD := Color("#E0B23A")
const COL_KHAKI := Color("#A38C64")

const COL_GALABEYA := Color("#EFE2C4")
const COL_VEST_BROWN := Color("#6E482C")
const COL_WHITE_HAIR := Color("#EAE6DC")
const COL_TAQIYAH_BEIGE := Color("#CBB896")
const COL_NEWSPAPER := Color("#E5DEC9")

const COL_VIP_SUIT := Color("#262930")
const COL_VIP_SHIRT := Color("#EFECE4")
const COL_VIP_GOLD := Color("#E0B23A")
const COL_SUNGLASSES := Color("#17171B")

# Extra food item palette (potato, egg, pickles, platter)
const COL_POTATO := Color("#E6B840")
const COL_POTATO_CRISP := Color("#C98E28")
const COL_EGG_WHITE := Color("#F5F0E3")
const COL_EGG_YOLK := Color("#E89224")
const COL_PICKLE_TURNIP := Color("#B83254")
const COL_PICKLE_CHILI := Color("#4D8834")
const COL_PICKLE_LEMON := Color("#DFB938")
const COL_SALAD := Color("#5A913B")

static var _matte_mat: StandardMaterial3D
static var _metal_mat: StandardMaterial3D
static var _guide_mat: StandardMaterial3D
static var _char_mesh_cache: Dictionary = {}
static var _item_mesh_cache: Dictionary = {}


static func get_matte_material() -> StandardMaterial3D:
	if _matte_mat == null:
		_matte_mat = StandardMaterial3D.new()
		_matte_mat.albedo_color = Color.WHITE
		_matte_mat.vertex_color_use_as_albedo = true
		_matte_mat.vertex_color_is_srgb = true
		_matte_mat.roughness = 0.90
		_matte_mat.metallic = 0.0
	return _matte_mat


static func get_metal_material() -> StandardMaterial3D:
	if _metal_mat == null:
		_metal_mat = StandardMaterial3D.new()
		_metal_mat.albedo_color = Color.WHITE
		_metal_mat.vertex_color_use_as_albedo = true
		_metal_mat.vertex_color_is_srgb = true
		_metal_mat.roughness = 0.50
		_metal_mat.metallic = 0.32
	return _metal_mat


static func get_guide_material() -> StandardMaterial3D:
	if _guide_mat == null:
		_guide_mat = StandardMaterial3D.new()
		_guide_mat.albedo_color = Color.WHITE
		_guide_mat.vertex_color_use_as_albedo = true
		_guide_mat.vertex_color_is_srgb = true
		_guide_mat.roughness = 0.75
		_guide_mat.metallic = 0.0
		_guide_mat.emission_enabled = true
		_guide_mat.emission = Color("#28C83C")
		_guide_mat.emission_energy_multiplier = 0.55
	return _guide_mat


static func _append_flat_primitive(
	st: SurfaceTool,
	prim: PrimitiveMesh,
	color: Color,
	xform: Transform3D = Transform3D.IDENTITY
) -> void:
	var arrays := prim.get_mesh_arrays()
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var norms: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var basis_inv_t := xform.basis.inverse().transposed()

	st.set_color(color)
	if indices.size() > 0:
		var tri_count := indices.size() / 3
		for t in tri_count:
			var i0 := indices[t * 3]
			var i1 := indices[t * 3 + 1]
			var i2 := indices[t * 3 + 2]
			var p0 := xform * verts[i0]
			var p1 := xform * verts[i1]
			var p2 := xform * verts[i2]
			var avg_n := (basis_inv_t * (norms[i0] + norms[i1] + norms[i2])).normalized()
			var face_n := (p2 - p0).cross(p1 - p0).normalized()
			if face_n.length_squared() < 0.0001:
				face_n = avg_n
			elif face_n.dot(avg_n) < 0.0:
				face_n = -face_n
			st.set_normal(face_n)
			st.add_vertex(p0)
			st.set_normal(face_n)
			st.add_vertex(p1)
			st.set_normal(face_n)
			st.add_vertex(p2)
	else:
		var tri_count := verts.size() / 3
		for t in tri_count:
			var i0 := t * 3
			var i1 := i0 + 1
			var i2 := i0 + 2
			var p0 := xform * verts[i0]
			var p1 := xform * verts[i1]
			var p2 := xform * verts[i2]
			var avg_n := (basis_inv_t * (norms[i0] + norms[i1] + norms[i2])).normalized()
			var face_n := (p2 - p0).cross(p1 - p0).normalized()
			if face_n.length_squared() < 0.0001:
				face_n = avg_n
			elif face_n.dot(avg_n) < 0.0:
				face_n = -face_n
			st.set_normal(face_n)
			st.add_vertex(p0)
			st.set_normal(face_n)
			st.add_vertex(p1)
			st.set_normal(face_n)
			st.add_vertex(p2)


static func add_box(
	st: SurfaceTool,
	size: Vector3,
	color: Color,
	pos: Vector3 = Vector3.ZERO,
	rot: Vector3 = Vector3.ZERO
) -> void:
	var m := BoxMesh.new()
	m.size = size
	var xf := Transform3D(Basis.from_euler(rot), pos)
	_append_flat_primitive(st, m, color, xf)


static func add_cyl(
	st: SurfaceTool,
	rt: float,
	rb: float,
	h: float,
	seg: int,
	color: Color,
	pos: Vector3 = Vector3.ZERO,
	rot: Vector3 = Vector3.ZERO,
	scl: Vector3 = Vector3.ONE
) -> void:
	var m := CylinderMesh.new()
	m.top_radius = rt
	m.bottom_radius = rb
	m.height = h
	m.radial_segments = seg
	m.rings = 1
	var b := Basis.from_euler(rot).scaled(scl)
	_append_flat_primitive(st, m, color, Transform3D(b, pos))


static func add_sph(
	st: SurfaceTool,
	r: float,
	seg: int,
	color: Color,
	pos: Vector3 = Vector3.ZERO,
	scl: Vector3 = Vector3.ONE
) -> void:
	var m := SphereMesh.new()
	m.radius = r
	m.height = r * 2.0
	m.radial_segments = seg
	m.rings = maxi(3, roundi(float(seg) * 0.5))
	var b := Basis.IDENTITY.scaled(scl)
	_append_flat_primitive(st, m, color, Transform3D(b, pos))


static func add_torus(
	st: SurfaceTool,
	major_r: float,
	tube_r: float,
	rings: int,
	ring_segs: int,
	color: Color,
	pos: Vector3 = Vector3.ZERO,
	rot: Vector3 = Vector3.ZERO
) -> void:
	var m := TorusMesh.new()
	m.outer_radius = major_r + tube_r
	m.inner_radius = maxf(0.002, major_r - tube_r)
	m.rings = rings
	m.ring_segments = ring_segs
	var xf := Transform3D(Basis.from_euler(rot), pos)
	_append_flat_primitive(st, m, color, xf)


static func add_lathe(
	st: SurfaceTool,
	points: Array[Vector2],
	seg: int,
	color: Color,
	pos: Vector3 = Vector3.ZERO
) -> void:
	st.set_color(color)
	var da := TAU / float(seg)
	for i in range(points.size() - 1):
		var r0 := points[i].x
		var y0 := points[i].y
		var r1 := points[i + 1].x
		var y1 := points[i + 1].y
		for s in seg:
			var a0 := float(s) * da
			var a1 := float(s + 1) * da
			var c0 := cos(a0)
			var s0 := sin(a0)
			var c1 := cos(a1)
			var s1 := sin(a1)
			var p00 := pos + Vector3(r0 * c0, y0, r0 * s0)
			var p10 := pos + Vector3(r0 * c1, y0, r0 * s1)
			var p01 := pos + Vector3(r1 * c0, y1, r1 * s0)
			var p11 := pos + Vector3(r1 * c1, y1, r1 * s1)

			if r1 > 0.0001:
				var n1 := (p00 - p11).cross(p01 - p11).normalized()
				if n1.length_squared() > 0.0001:
					st.set_normal(n1)
					st.add_vertex(p11)
					st.set_normal(n1)
					st.add_vertex(p01)
					st.set_normal(n1)
					st.add_vertex(p00)
			if r0 > 0.0001:
				var n2 := (p10 - p11).cross(p00 - p11).normalized()
				if n2.length_squared() > 0.0001:
					st.set_normal(n2)
					st.add_vertex(p11)
					st.set_normal(n2)
					st.add_vertex(p00)
					st.set_normal(n2)
					st.add_vertex(p10)


static func begin_surface() -> SurfaceTool:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	return st


static func finish_surface(st: SurfaceTool, mat: Material) -> ArrayMesh:
	var mesh := st.commit()
	if mesh.get_surface_count() > 0:
		mesh.surface_set_material(0, mat)
	return mesh


## Builds a flat-round baladi bread loaf (عيش بلدي). Base sits at y = 0.
static func build_bread_mesh(scale_val: float = 0.85) -> ArrayMesh:
	var st := begin_surface()
	add_cyl(st, 0.27 * scale_val, 0.28 * scale_val, 0.045 * scale_val, 10, COL_BREAD, Vector3(0, 0.0225 * scale_val, 0))
	add_cyl(st, 0.20 * scale_val, 0.265 * scale_val, 0.04 * scale_val, 10, COL_BREAD_TOP, Vector3(0, 0.062 * scale_val, 0))
	add_cyl(st, 0.11 * scale_val, 0.15 * scale_val, 0.012 * scale_val, 8, COL_BREAD_EDGE, Vector3(0.02 * scale_val, 0.086 * scale_val, -0.02 * scale_val))
	return finish_surface(st, get_matte_material())


## Builds crispy Egyptian taameya patties (طعمية). Base sits at y = 0.
static func build_taameya_mesh(scale_val: float = 0.85) -> ArrayMesh:
	var st := begin_surface()
	var offsets: Array[Vector3] = [
		Vector3(-0.10, 0.042, 0.055),
		Vector3(0.10, 0.042, 0.045),
		Vector3(0.0, 0.042, -0.095),
	]
	for off in offsets:
		add_cyl(st, 0.125 * scale_val, 0.135 * scale_val, 0.08 * scale_val, 8, COL_TAAMEYA_CRUST, off * scale_val)
		add_cyl(st, 0.09 * scale_val, 0.10 * scale_val, 0.09 * scale_val, 8, COL_TAAMEYA, (off + Vector3(0, 0.008, 0)) * scale_val)
	return finish_surface(st, get_matte_material())


## Builds a stuffed ful/taameya sandwich mesh (baladi bread + filling + tomato bits).
static func build_ful_sandwich_mesh(scale_val: float = 0.9) -> ArrayMesh:
	var st := begin_surface()
	add_cyl(st, 0.29 * scale_val, 0.30 * scale_val, 0.07 * scale_val, 10, COL_BREAD_EDGE, Vector3(0, 0.035 * scale_val, 0))
	add_cyl(st, 0.305 * scale_val, 0.305 * scale_val, 0.038 * scale_val, 10, COL_TAAMEYA, Vector3(0, 0.062 * scale_val, 0))
	add_cyl(st, 0.25 * scale_val, 0.295 * scale_val, 0.06 * scale_val, 10, COL_BREAD, Vector3(0, 0.098 * scale_val, 0))
	add_cyl(st, 0.17 * scale_val, 0.25 * scale_val, 0.035 * scale_val, 10, COL_BREAD_TOP, Vector3(0, 0.158 * scale_val, 0))
	for i in 3:
		var a := float(i) * 2.1 + 0.5
		add_sph(st, 0.026 * scale_val, 5, COL_TOMATO, Vector3(cos(a) * 0.30 * scale_val, 0.078 * scale_val, sin(a) * 0.30 * scale_val))
	return finish_surface(st, get_matte_material())


## Builds a low-poly painted floor zone marker (flat ring + subtle center pad).
static func build_floor_ring_mesh(radius: float, col_border: Color, col_fill: Color) -> ArrayMesh:
	var st := begin_surface()
	add_cyl(st, radius, radius, 0.018, 12, col_border, Vector3(0, 0.009, 0))
	add_cyl(st, radius * 0.80, radius * 0.80, 0.022, 12, col_fill, Vector3(0, 0.011, 0))
	return finish_surface(st, get_matte_material())


## Builds the Egyptian baladi bakery oven + wooden bread counter (replaces raw sacks).
static func build_bakery_oven_mesh() -> ArrayMesh:
	var st := begin_surface()
	# Brick counter base
	add_box(st, Vector3(1.36, 0.82, 1.02), COL_OVEN_BRICK, Vector3(0, 0.41, 0))
	# Stone counter slab
	add_box(st, Vector3(1.44, 0.08, 1.10), COL_CART_CREAM, Vector3(0, 0.86, 0))
	# Clay oven dome on back-left of slab
	add_cyl(st, 0.42, 0.52, 0.56, 10, COL_OVEN_CLAY, Vector3(-0.18, 1.18, -0.10))
	add_sph(st, 0.42, 8, COL_OVEN_CLAY, Vector3(-0.18, 1.46, -0.10), Vector3(1.0, 0.62, 1.0))
	# Small chimney pipe on top-back
	add_cyl(st, 0.10, 0.12, 0.42, 8, COL_OVEN_BRICK, Vector3(-0.18, 1.84, -0.22))
	add_cyl(st, 0.14, 0.11, 0.06, 8, COL_OVEN_DARK, Vector3(-0.18, 2.05, -0.22))
	# Oven mouth arch facing +Z with warm ember interior (no extra light)
	add_box(st, Vector3(0.46, 0.34, 0.16), COL_OVEN_BRICK, Vector3(-0.18, 1.07, 0.32))
	add_box(st, Vector3(0.32, 0.24, 0.18), COL_OVEN_DARK, Vector3(-0.18, 1.04, 0.34))
	add_box(st, Vector3(0.26, 0.08, 0.19), COL_OVEN_EMBER, Vector3(-0.18, 0.96, 0.35))
	# Wooden bread rack tray on right-front of counter
	add_box(st, Vector3(0.56, 0.04, 0.62), COL_WOOD, Vector3(0.38, 0.92, 0.16))
	add_box(st, Vector3(0.58, 0.06, 0.04), COL_WOOD_DARK, Vector3(0.38, 0.94, 0.47))
	add_box(st, Vector3(0.58, 0.06, 0.04), COL_WOOD_DARK, Vector3(0.38, 0.94, -0.15))
	return finish_surface(st, get_matte_material())


## Builds the visible street trash bin body.
static func build_trash_bin_mesh() -> ArrayMesh:
	var st := begin_surface()
	add_cyl(st, 0.34, 0.27, 0.78, 10, COL_TRASH_BODY, Vector3(0, 0.39, 0))
	add_cyl(st, 0.365, 0.355, 0.08, 10, COL_CART_RED, Vector3(0, 0.75, 0))
	add_cyl(st, 0.32, 0.31, 0.05, 10, COL_TRASH_DARK, Vector3(0, 0.22, 0))
	add_cyl(st, 0.34, 0.33, 0.05, 10, COL_TRASH_DARK, Vector3(0, 0.50, 0))
	return finish_surface(st, get_matte_material())


## Builds the trash bin lid (pivoted separately so it wobbles on discard).
static func build_trash_lid_mesh() -> ArrayMesh:
	var st := begin_surface()
	add_cyl(st, 0.35, 0.38, 0.07, 10, COL_STEEL_DARK, Vector3(0, 0.035, 0))
	add_box(st, Vector3(0.20, 0.06, 0.06), COL_CART_RED, Vector3(0, 0.09, 0))
	return finish_surface(st, get_matte_material())


## Builds a bold, high-contrast floating downward-pointing guide arrow mesh (~1.5x scale).
static func build_guide_arrow_mesh() -> ArrayMesh:
	var st := begin_surface()
	# Wide pointed downward arrowhead (inverted cone via cylinder)
	add_cyl(st, 0.56, 0.02, 0.72, 6, COL_GUIDE_BRIGHT, Vector3(0, 0.36, 0))
	# Crisp dark-emerald collar for strong silhouette contrast against walls/bubbles/awning
	add_cyl(st, 0.58, 0.58, 0.09, 6, COL_GUIDE_TRIM, Vector3(0, 0.72, 0))
	# Bold bright chartreuse-lime shaft
	add_box(st, Vector3(0.36, 0.64, 0.36), COL_GUIDE_SHAFT, Vector3(0, 1.08, 0))
	# Top dark-emerald cap accent
	add_box(st, Vector3(0.42, 0.12, 0.42), COL_GUIDE_TRIM, Vector3(0, 1.44, 0))
	return finish_surface(st, get_guide_material())


## Builds a stylized cash note stack mesh matching design/src/lib.js noteStack().
static func build_note_stack_mesh(layers: int = 3, scale_val: float = 0.85) -> ArrayMesh:
	var st := begin_surface()
	for i in layers:
		var yaw := 0.08 if (i % 2 == 1) else -0.06
		var col := COL_NOTE if (i % 2 == 1) else COL_NOTE_ALT
		var y := (0.035 + float(i) * 0.075) * scale_val
		add_box(st, Vector3(0.62, 0.07, 0.32) * scale_val, col, Vector3(0, y, 0), Vector3(0, yaw, 0))
		add_box(st, Vector3(0.14, 0.075, 0.335) * scale_val, COL_NOTE_BAND, Vector3(0, y, 0), Vector3(0, yaw, 0))
	return finish_surface(st, get_matte_material())


## Builds the copper qidra body + handles (metal material) matching lib.js qidra().
static func build_qidra_body_mesh(scale_val: float = 1.0) -> ArrayMesh:
	var st := begin_surface()
	var body_pts: Array[Vector2] = [
		Vector2(0.0, 0.0),
		Vector2(0.34 * scale_val, 0.0),
		Vector2(0.46 * scale_val, 0.08 * scale_val),
		Vector2(0.52 * scale_val, 0.26 * scale_val),
		Vector2(0.50 * scale_val, 0.46 * scale_val),
		Vector2(0.40 * scale_val, 0.62 * scale_val),
		Vector2(0.33 * scale_val, 0.70 * scale_val),
		Vector2(0.35 * scale_val, 0.76 * scale_val),
		Vector2(0.30 * scale_val, 0.78 * scale_val),
	]
	add_lathe(st, body_pts, 12, COL_COPPER)
	for s in [-1.0, 1.0]:
		add_box(st, Vector3(0.05, 0.16, 0.05) * scale_val, COL_COPPER_DARK, Vector3(s * 0.54 * scale_val, 0.42 * scale_val, 0))
		add_box(st, Vector3(0.09, 0.04, 0.05) * scale_val, COL_COPPER_DARK, Vector3(s * 0.50 * scale_val, 0.49 * scale_val, 0))
		add_box(st, Vector3(0.09, 0.04, 0.05) * scale_val, COL_COPPER_DARK, Vector3(s * 0.50 * scale_val, 0.35 * scale_val, 0))
	return finish_surface(st, get_metal_material())


## Builds the copper qidra lid (metal material) so it can gently rattle while cooking.
static func build_qidra_lid_mesh(scale_val: float = 1.0) -> ArrayMesh:
	var st := begin_surface()
	var lid_pts: Array[Vector2] = [
		Vector2(0.30 * scale_val, 0.78 * scale_val),
		Vector2(0.36 * scale_val, 0.78 * scale_val),
		Vector2(0.34 * scale_val, 0.82 * scale_val),
		Vector2(0.24 * scale_val, 0.90 * scale_val),
		Vector2(0.10 * scale_val, 0.96 * scale_val),
		Vector2(0.0, 0.98 * scale_val),
	]
	add_lathe(st, lid_pts, 12, COL_COPPER_LIGHT)
	add_sph(st, 0.06 * scale_val, 6, COL_WOOD_DARK, Vector3(0, 1.0 * scale_val, 0))
	return finish_surface(st, get_metal_material())


## Builds crispy golden potato fries in a red/cream carton (بطاطس). Base sits at y = 0.
static func build_potato_mesh(scale_val: float = 0.85) -> ArrayMesh:
	var st := begin_surface()
	add_cyl(st, 0.22 * scale_val, 0.16 * scale_val, 0.12 * scale_val, 8, COL_CART_RED, Vector3(0, 0.06 * scale_val, 0))
	add_cyl(st, 0.23 * scale_val, 0.22 * scale_val, 0.02 * scale_val, 8, COL_CART_CREAM, Vector3(0, 0.12 * scale_val, 0))
	var offsets: Array[Vector3] = [
		Vector3(-0.08, 0.14, 0.04),
		Vector3(0.08, 0.15, 0.05),
		Vector3(0.0, 0.16, -0.06),
		Vector3(-0.04, 0.15, -0.02),
		Vector3(0.05, 0.14, -0.04),
	]
	for i in offsets.size():
		var col := COL_POTATO if (i % 2 == 0) else COL_POTATO_CRISP
		var rot := Vector3(0.15 * float(i - 2), float(i) * 0.6, 0.12 * float(i - 1))
		add_box(st, Vector3(0.055, 0.16, 0.055) * scale_val, col, offsets[i] * scale_val, rot)
	return finish_surface(st, get_matte_material())


## Builds an Egyptian egg/shakshuka dish on a pan plate (بيض). Base sits at y = 0.
static func build_egg_mesh(scale_val: float = 0.85) -> ArrayMesh:
	var st := begin_surface()
	add_cyl(st, 0.26 * scale_val, 0.24 * scale_val, 0.04 * scale_val, 10, COL_STEEL_DARK, Vector3(0, 0.02 * scale_val, 0))
	add_cyl(st, 0.21 * scale_val, 0.21 * scale_val, 0.02 * scale_val, 10, COL_TOMATO, Vector3(0, 0.042 * scale_val, 0))
	for off in [Vector2(-0.065, 0.03), Vector2(0.075, -0.03)]:
		add_cyl(st, 0.095 * scale_val, 0.10 * scale_val, 0.022 * scale_val, 8, COL_EGG_WHITE, Vector3(off.x, 0.055, off.y) * scale_val)
		add_sph(st, 0.048 * scale_val, 6, COL_EGG_YOLK, Vector3(off.x, 0.072, off.y) * scale_val, Vector3(1.0, 0.65, 1.0))
	return finish_surface(st, get_matte_material())


## Builds a colorful Egyptian pickles bowl (مخلل). Base sits at y = 0.
static func build_pickles_mesh(scale_val: float = 0.85) -> ArrayMesh:
	var st := begin_surface()
	add_cyl(st, 0.24 * scale_val, 0.16 * scale_val, 0.11 * scale_val, 10, COL_CART_CREAM, Vector3(0, 0.055 * scale_val, 0))
	add_cyl(st, 0.20 * scale_val, 0.18 * scale_val, 0.03 * scale_val, 8, COL_PICKLE_TURNIP, Vector3(-0.04 * scale_val, 0.105 * scale_val, 0.03 * scale_val))
	add_cyl(st, 0.10 * scale_val, 0.10 * scale_val, 0.04 * scale_val, 8, COL_PICKLE_LEMON, Vector3(0.08 * scale_val, 0.11 * scale_val, -0.02 * scale_val))
	add_box(st, Vector3(0.05, 0.04, 0.16) * scale_val, COL_PICKLE_CHILI, Vector3(0.0, 0.12, 0.05) * scale_val, Vector3(0.2, 0.5, 0.0))
	return finish_surface(st, get_matte_material())


## Builds a family platter tray with ful bowl, taameya, bread, and salad (أطباق عائلية). Base sits at y = 0.
static func build_platter_mesh(scale_val: float = 0.85) -> ArrayMesh:
	var st := begin_surface()
	add_cyl(st, 0.34 * scale_val, 0.30 * scale_val, 0.04 * scale_val, 12, COL_COPPER_LIGHT, Vector3(0, 0.02 * scale_val, 0))
	add_cyl(st, 0.14 * scale_val, 0.10 * scale_val, 0.08 * scale_val, 8, COL_CART_CREAM, Vector3(-0.10 * scale_val, 0.06 * scale_val, -0.04 * scale_val))
	add_cyl(st, 0.11 * scale_val, 0.11 * scale_val, 0.02 * scale_val, 8, COL_FUL, Vector3(-0.10 * scale_val, 0.10 * scale_val, -0.04 * scale_val))
	add_cyl(st, 0.11 * scale_val, 0.12 * scale_val, 0.04 * scale_val, 8, COL_BREAD, Vector3(0.13 * scale_val, 0.055 * scale_val, 0.06 * scale_val))
	add_cyl(st, 0.08 * scale_val, 0.09 * scale_val, 0.045 * scale_val, 6, COL_TAAMEYA, Vector3(0.12 * scale_val, 0.058 * scale_val, -0.10 * scale_val))
	add_sph(st, 0.065 * scale_val, 6, COL_SALAD, Vector3(-0.08 * scale_val, 0.065 * scale_val, 0.14 * scale_val), Vector3(1.1, 0.55, 1.0))
	return finish_surface(st, get_matte_material())


## Returns a cached food item mesh for any supported item kind.
static func get_item_mesh(item_kind: String, scale_val: float = 0.75) -> ArrayMesh:
	var key := "%s_%.2f" % [item_kind, scale_val]
	if _item_mesh_cache.has(key):
		return _item_mesh_cache[key] as ArrayMesh
	var mesh: ArrayMesh
	match item_kind:
		"bread":
			mesh = build_bread_mesh(scale_val)
		"taameya":
			mesh = build_taameya_mesh(scale_val)
		"potato":
			mesh = build_potato_mesh(scale_val)
		"egg":
			mesh = build_egg_mesh(scale_val)
		"pickles":
			mesh = build_pickles_mesh(scale_val)
		"platter":
			mesh = build_platter_mesh(scale_val)
		_:
			mesh = build_ful_sandwich_mesh(scale_val)
	_item_mesh_cache[key] = mesh
	return mesh


## Builds distinct flat-shaded low-poly station prop meshes for ExtraStation (potato, egg, pickles, platter).
static func build_extra_station_mesh(station_kind: String) -> ArrayMesh:
	var st := begin_surface()
	match station_kind:
		"potato":
			# Stainless & teal deep fryer counter with oil vat, wire basket, and hood
			add_box(st, Vector3(1.26, 0.80, 0.96), COL_CART_TEAL, Vector3(0, 0.40, 0))
			add_box(st, Vector3(1.34, 0.08, 1.04), COL_STEEL, Vector3(0, 0.84, 0))
			add_box(st, Vector3(0.56, 0.18, 0.54), COL_STEEL_DARK, Vector3(-0.26, 0.96, -0.05))
			add_box(st, Vector3(0.46, 0.04, 0.44), COL_POTATO, Vector3(-0.26, 1.04, -0.05))
			add_box(st, Vector3(0.32, 0.12, 0.34), COL_STEEL, Vector3(-0.26, 1.12, 0.04))
			add_box(st, Vector3(0.05, 0.05, 0.28), COL_CART_RED, Vector3(-0.26, 1.16, 0.30))
			add_box(st, Vector3(0.54, 0.04, 0.62), COL_WOOD, Vector3(0.34, 0.90, 0.10))
		"egg":
			# Warm brick/copper egg & shakshuka griddle station
			add_box(st, Vector3(1.26, 0.80, 0.96), COL_OVEN_BRICK, Vector3(0, 0.40, 0))
			add_box(st, Vector3(1.34, 0.08, 1.04), COL_CART_CREAM, Vector3(0, 0.84, 0))
			add_cyl(st, 0.34, 0.32, 0.07, 10, COL_STEEL_DARK, Vector3(-0.26, 0.92, -0.05))
			add_cyl(st, 0.28, 0.28, 0.03, 10, COL_TOMATO, Vector3(-0.26, 0.95, -0.05))
			add_cyl(st, 0.10, 0.10, 0.03, 8, COL_EGG_WHITE, Vector3(-0.32, 0.97, -0.02))
			add_sph(st, 0.05, 6, COL_EGG_YOLK, Vector3(-0.32, 0.99, -0.02), Vector3(1.0, 0.65, 1.0))
			add_box(st, Vector3(0.52, 0.04, 0.60), COL_WOOD, Vector3(0.34, 0.90, 0.10))
		"pickles":
			# Wooden pickles stand with colorful jars/barrels (red turnip, green chili, yellow lemon)
			add_box(st, Vector3(1.24, 0.80, 0.94), COL_WOOD, Vector3(0, 0.40, 0))
			add_box(st, Vector3(1.32, 0.08, 1.02), COL_WOOD_DARK, Vector3(0, 0.84, 0))
			add_cyl(st, 0.17, 0.16, 0.34, 8, COL_PICKLE_TURNIP, Vector3(-0.38, 1.05, -0.18))
			add_cyl(st, 0.18, 0.18, 0.04, 8, COL_CART_CREAM, Vector3(-0.38, 1.23, -0.18))
			add_cyl(st, 0.17, 0.16, 0.34, 8, COL_PICKLE_CHILI, Vector3(-0.02, 1.05, -0.22))
			add_cyl(st, 0.18, 0.18, 0.04, 8, COL_CART_CREAM, Vector3(-0.02, 1.23, -0.22))
			add_cyl(st, 0.17, 0.16, 0.34, 8, COL_PICKLE_LEMON, Vector3(-0.20, 1.05, 0.18))
			add_cyl(st, 0.18, 0.18, 0.04, 8, COL_CART_CREAM, Vector3(-0.20, 1.23, 0.18))
			add_box(st, Vector3(0.54, 0.04, 0.62), COL_CART_CREAM, Vector3(0.34, 0.90, 0.10))
		_:
			# Ornate teal & copper family platter serving counter
			add_box(st, Vector3(1.42, 0.82, 1.00), COL_CART_TEAL_DARK, Vector3(0, 0.41, 0))
			add_box(st, Vector3(1.44, 0.14, 1.02), COL_COPPER, Vector3(0, 0.72, 0))
			add_box(st, Vector3(1.50, 0.08, 1.08), COL_CART_CREAM, Vector3(0, 0.86, 0))
			add_box(st, Vector3(0.84, 0.04, 0.72), COL_WOOD, Vector3(0.22, 0.92, 0.06))
			add_cyl(st, 0.22, 0.18, 0.24, 10, COL_COPPER_LIGHT, Vector3(-0.42, 1.02, -0.12))
	return finish_surface(st, get_matte_material())


## Builds the Stage 6+ Delivery Point counter with red/cream striped awning, order clipboard, and packing mat.
static func build_delivery_station_mesh() -> ArrayMesh:
	var st := begin_surface()
	# Teal counter base + red front accent band + cream slab top
	add_box(st, Vector3(1.24, 0.80, 0.96), COL_CART_TEAL_DARK, Vector3(0, 0.40, 0))
	add_box(st, Vector3(1.28, 0.14, 1.00), COL_CART_RED, Vector3(0, 0.68, 0))
	add_box(st, Vector3(1.34, 0.08, 1.06), COL_CART_CREAM, Vector3(0, 0.84, 0))

	# Four corner awning posts
	for sx in [-0.56, 0.56]:
		for sz in [-0.42, 0.42]:
			add_box(st, Vector3(0.07, 1.08, 0.07), COL_STEEL_DARK, Vector3(sx, 1.38, sz))

	# Red/cream striped delivery awning slanted gently toward standing side (-X)
	var awning_tilt := Vector3(0.0, 0.0, 0.16)
	add_box(st, Vector3(1.42, 0.06, 1.12), COL_CART_TEAL_DARK, Vector3(-0.04, 1.92, 0.0), awning_tilt)
	for i in 5:
		var z_off := -0.44 + float(i) * 0.22
		var stripe_col := COL_CART_RED if (i % 2 == 0) else COL_CART_CREAM
		add_box(st, Vector3(1.46, 0.07, 0.21), stripe_col, Vector3(-0.04, 1.96, z_off), awning_tilt)
	# Small delivery box rooftop emblem
	add_box(st, Vector3(0.32, 0.22, 0.32), COL_CART_RED, Vector3(0.0, 2.13, 0.0), awning_tilt)
	add_box(st, Vector3(0.34, 0.06, 0.34), COL_CART_CREAM, Vector3(0.0, 2.24, 0.0), awning_tilt)
	add_box(st, Vector3(0.08, 0.24, 0.35), COL_GOLD, Vector3(0.0, 2.14, 0.0), awning_tilt)

	# Order clipboard on left-back of counter
	add_box(st, Vector3(0.28, 0.03, 0.36), COL_WOOD, Vector3(-0.34, 0.90, -0.20), Vector3(0.0, 0.14, 0.0))
	add_box(st, Vector3(0.22, 0.036, 0.29), COL_CART_CREAM, Vector3(-0.34, 0.905, -0.19), Vector3(0.0, 0.14, 0.0))
	add_box(st, Vector3(0.11, 0.045, 0.06), COL_COPPER, Vector3(-0.36, 0.915, -0.34), Vector3(0.0, 0.14, 0.0))
	add_box(st, Vector3(0.15, 0.04, 0.025), COL_CART_RED, Vector3(-0.34, 0.91, -0.22), Vector3(0.0, 0.14, 0.0))
	add_box(st, Vector3(0.15, 0.04, 0.025), COL_CART_RED, Vector3(-0.33, 0.91, -0.14), Vector3(0.0, 0.14, 0.0))

	# Wooden packing tray mat on counter right-front
	add_box(st, Vector3(0.58, 0.03, 0.58), COL_WOOD, Vector3(0.22, 0.895, 0.08))
	return finish_surface(st, get_matte_material())


## Builds a packed takeout delivery box mesh (صندوق الدليفري). Base sits at y = 0.
static func build_delivery_box_mesh(scale_val: float = 0.85) -> ArrayMesh:
	var st := begin_surface()
	add_box(st, Vector3(0.42, 0.24, 0.42) * scale_val, COL_BREAD, Vector3(0.0, 0.12 * scale_val, 0.0))
	add_box(st, Vector3(0.45, 0.06, 0.45) * scale_val, COL_CART_RED, Vector3(0.0, 0.25 * scale_val, 0.0))
	add_box(st, Vector3(0.10, 0.26, 0.44) * scale_val, COL_CART_CREAM, Vector3(0.0, 0.14 * scale_val, 0.0))
	add_box(st, Vector3(0.18, 0.05, 0.06) * scale_val, COL_WOOD_DARK, Vector3(0.0, 0.30 * scale_val, 0.0))
	return finish_surface(st, get_matte_material())


## Returns cached low-poly flat-shaded character meshes & rig parameters for a given character type.
## Types: "effendi", "schoolkid", "grandmother", "tuktuk_driver", "elderly_man", "vip", "delivery_guest".
static func get_character_meshes(char_type: String) -> Dictionary:
	var key := char_type if char_type in ["effendi", "schoolkid", "grandmother", "tuktuk_driver", "elderly_man", "vip", "delivery_guest"] else "effendi"
	if _char_mesh_cache.has(key):
		return _char_mesh_cache[key] as Dictionary
	var data := _build_character_meshes(key)
	_char_mesh_cache[key] = data
	return data


static func _build_character_meshes(char_type: String) -> Dictionary:
	var mat := get_matte_material()
	const HIP_Y := 0.62
	const W := 0.44
	const TORSO_H := 0.62
	const ARM_LEN := 0.50

	var scale_val := 1.0
	var sit_offset_y := 0.0
	var shirt_col := COL_SHIRT
	var trouser_col := COL_TROUSER
	var sleeve_col := COL_SHIRT
	var shoe_col := COL_SHOE

	match char_type:
		"schoolkid":
			scale_val = 0.76
			sit_offset_y = 0.09
			shirt_col = COL_KID_SHIRT
			sleeve_col = COL_KID_SHIRT
			trouser_col = COL_KID_SHORTS
			shoe_col = COL_CAP_DARK
		"grandmother":
			scale_val = 0.92
			sit_offset_y = 0.03
			shirt_col = COL_ROBE_DARK
			sleeve_col = COL_ROBE_DARK
			trouser_col = COL_ROBE_DARK
			shoe_col = COL_ROBE_DARK
		"tuktuk_driver":
			scale_val = 1.0
			shirt_col = COL_TUK_TEAL
			sleeve_col = COL_TUK_TEAL
			trouser_col = COL_KHAKI
		"elderly_man":
			scale_val = 0.96
			sit_offset_y = 0.015
			shirt_col = COL_GALABEYA
			sleeve_col = COL_GALABEYA
			trouser_col = COL_GALABEYA
		"vip":
			scale_val = 1.04
			shirt_col = COL_VIP_SUIT
			sleeve_col = COL_VIP_SUIT
			trouser_col = COL_VIP_SUIT
			shoe_col = COL_CAP_DARK
		"delivery_guest":
			scale_val = 0.98
			shirt_col = COL_CART_TEAL
			sleeve_col = COL_CART_TEAL
			trouser_col = COL_TROUSER
			shoe_col = COL_CAP_DARK

	var leg_l_mesh: ArrayMesh
	var leg_r_mesh: ArrayMesh
	for side in [-1.0, 1.0]:
		var leg_st := begin_surface()
		var leg_h := HIP_Y - 0.06
		if char_type == "schoolkid":
			add_cyl(leg_st, 0.10, 0.095, leg_h * 0.42, 6, COL_KID_SHORTS, Vector3(0, -leg_h * 0.21, 0))
			add_cyl(leg_st, 0.08, 0.075, leg_h * 0.34, 6, COL_SKIN_LIGHT, Vector3(0, -leg_h * 0.58, 0))
			add_cyl(leg_st, 0.078, 0.075, leg_h * 0.26, 6, COL_SOCK_WHITE, Vector3(0, -leg_h * 0.86, 0))
			add_box(leg_st, Vector3(0.14, 0.07, 0.24), shoe_col, Vector3(0, -HIP_Y + 0.035, 0.04))
		elif char_type == "grandmother":
			add_cyl(leg_st, 0.11, 0.12, leg_h * 0.88, 6, COL_ROBE_DARK, Vector3(0, -leg_h * 0.44, 0))
			add_box(leg_st, Vector3(0.14, 0.07, 0.22), COL_TARHA_BLACK, Vector3(0, -HIP_Y + 0.035, 0.03))
		elif char_type == "elderly_man":
			add_cyl(leg_st, 0.105, 0.11, leg_h * 0.88, 6, COL_GALABEYA, Vector3(0, -leg_h * 0.44, 0))
			add_box(leg_st, Vector3(0.14, 0.07, 0.24), COL_SHOE, Vector3(0, -HIP_Y + 0.035, 0.04))
		else:
			add_cyl(leg_st, 0.10, 0.085, leg_h, 6, trouser_col, Vector3(0, -leg_h * 0.5, 0))
			add_box(leg_st, Vector3(0.14, 0.07, 0.24), shoe_col, Vector3(0, -HIP_Y + 0.035, 0.04))
		var built_leg := finish_surface(leg_st, mat)
		if side < 0.0:
			leg_l_mesh = built_leg
		else:
			leg_r_mesh = built_leg

	var body_st := begin_surface()
	if char_type == "grandmother":
		# Wide dark robe + purple shawl
		add_cyl(body_st, W * 0.56, W * 0.78, 0.42, 8, COL_ROBE_DARK, Vector3(0, -0.14, 0))
		add_cyl(body_st, W * 0.52, W * 0.62, TORSO_H, 8, COL_ROBE_DARK, Vector3(0, TORSO_H * 0.5, 0))
		add_cyl(body_st, W * 0.44, W * 0.66, 0.34, 8, COL_SHAWL_PURPLE, Vector3(0, TORSO_H - 0.14, 0))
		add_sph(body_st, W * 0.54, 8, COL_SHAWL_PURPLE, Vector3(0, TORSO_H - 0.01, 0), Vector3(1.10, 0.55, 0.90))
	elif char_type == "elderly_man":
		# Cream galabeya + brown vest
		add_cyl(body_st, W * 0.54, W * 0.66, 0.36, 8, COL_GALABEYA, Vector3(0, -0.10, 0))
		add_cyl(body_st, W * 0.50, W * 0.56, TORSO_H, 8, COL_GALABEYA, Vector3(0, TORSO_H * 0.5, 0))
		add_cyl(body_st, W * 0.52, W * 0.58, TORSO_H * 0.78, 8, COL_VEST_BROWN, Vector3(0, TORSO_H * 0.48, 0))
		add_box(body_st, Vector3(0.08, 0.42, 0.04), COL_GALABEYA, Vector3(0, TORSO_H * 0.52, W * 0.53))
		add_sph(body_st, W * 0.50, 8, COL_VEST_BROWN, Vector3(0, TORSO_H - 0.02, 0), Vector3(1.05, 0.55, 0.85))
		# Folded newspaper tucked under left arm
		add_box(body_st, Vector3(0.08, 0.24, 0.20), COL_NEWSPAPER, Vector3(-W * 0.55, TORSO_H * 0.35, 0.05), Vector3(0.18, 0.0, 0.10))
	else:
		add_box(body_st, Vector3(W * 0.95, 0.18, W * 0.60), trouser_col, Vector3(0, -0.03, 0))
		if char_type != "schoolkid":
			add_cyl(body_st, W * 0.565, W * 0.57, 0.06, 8, COL_BELT, Vector3(0, 0.03, 0))
		add_cyl(body_st, W * 0.50, W * 0.56, TORSO_H, 8, shirt_col, Vector3(0, TORSO_H * 0.5, 0))
		add_sph(body_st, W * 0.50, 8, shirt_col, Vector3(0, TORSO_H - 0.02, 0), Vector3(1.05, 0.55, 0.85))

		if char_type == "effendi":
			add_box(body_st, Vector3(0.07, 0.36, 0.03), COL_TIE, Vector3(0, TORSO_H - 0.22, W * 0.52))
			add_box(body_st, Vector3(0.10, 0.08, 0.035), COL_TIE, Vector3(0, TORSO_H - 0.01, W * 0.52))
		elif char_type == "schoolkid":
			# Vertical red stripe + red school backpack
			add_box(body_st, Vector3(0.06, 0.28, 0.03), COL_KID_BAG, Vector3(0, TORSO_H - 0.24, W * 0.52))
			add_box(body_st, Vector3(0.36, 0.42, 0.20), COL_KID_BAG, Vector3(0, TORSO_H * 0.50, -W * 0.60))
			add_box(body_st, Vector3(0.30, 0.10, 0.22), COL_CART_RED, Vector3(0, TORSO_H * 0.70, -W * 0.60))
		elif char_type == "tuktuk_driver":
			# Mustard horizontal stripes across teal shirt
			add_cyl(body_st, W * 0.54, W * 0.555, 0.09, 8, COL_TUK_MUSTARD, Vector3(0, TORSO_H * 0.36, 0))
			add_cyl(body_st, W * 0.52, W * 0.535, 0.09, 8, COL_TUK_MUSTARD, Vector3(0, TORSO_H * 0.66, 0))
		elif char_type == "vip":
			# White inner shirt V + bold gold tie, lapels, pocket square & belt buckle
			add_box(body_st, Vector3(0.16, 0.36, 0.032), COL_VIP_SHIRT, Vector3(0, TORSO_H - 0.18, W * 0.51))
			add_box(body_st, Vector3(0.08, 0.34, 0.038), COL_VIP_GOLD, Vector3(0, TORSO_H - 0.20, W * 0.535))
			add_box(body_st, Vector3(0.075, 0.17, 0.038), COL_VIP_GOLD, Vector3(-0.115, TORSO_H - 0.14, W * 0.525), Vector3(0, 0, -0.24))
			add_box(body_st, Vector3(0.075, 0.17, 0.038), COL_VIP_GOLD, Vector3(0.115, TORSO_H - 0.14, W * 0.525), Vector3(0, 0, 0.24))
			add_box(body_st, Vector3(0.07, 0.04, 0.03), COL_SIGN_YELLOW, Vector3(0.13, TORSO_H - 0.28, W * 0.525))
			add_box(body_st, Vector3(0.09, 0.07, 0.04), COL_VIP_GOLD, Vector3(0, 0.03, W * 0.565))
		elif char_type == "delivery_guest":
			# Cream courier chest stripe + insulated takeout backpack
			add_box(body_st, Vector3(0.10, 0.38, 0.03), COL_CART_CREAM, Vector3(0, TORSO_H - 0.22, W * 0.52))
			add_box(body_st, Vector3(0.40, 0.46, 0.24), COL_CART_RED, Vector3(0, TORSO_H * 0.52, -W * 0.64))
			add_box(body_st, Vector3(0.42, 0.10, 0.26), COL_CART_CREAM, Vector3(0, TORSO_H * 0.74, -W * 0.64))
			add_box(body_st, Vector3(0.10, 0.08, 0.04), COL_GOLD, Vector3(0, TORSO_H * 0.60, -W * 0.77))

	var head_y := TORSO_H + 0.20
	var hr := 0.23
	add_sph(body_st, hr, 8, COL_SKIN_LIGHT, Vector3(0, head_y, 0), Vector3(1.0, 1.08, 0.98))
	add_box(body_st, Vector3(0.05, 0.07, 0.06), COL_NOSE, Vector3(0, head_y - 0.03, hr * 0.95))
	for sd in [-1.0, 1.0]:
		add_box(body_st, Vector3(0.045, 0.05, 0.02), COL_EYE, Vector3(sd * 0.08, head_y + 0.03, hr * 0.93))

	match char_type:
		"effendi":
			add_sph(body_st, hr * 1.03, 8, COL_HAIR_EFFENDI, Vector3(0, head_y + hr * 0.50, -0.02), Vector3(1.0, 0.70, 1.02))
			for sd in [-1.0, 1.0]:
				add_torus(body_st, 0.055, 0.012, 8, 4, COL_GLASSES, Vector3(sd * 0.085, head_y + 0.035, hr * 0.95), Vector3(PI * 0.5, 0, 0))
			add_box(body_st, Vector3(0.06, 0.012, 0.012), COL_GLASSES, Vector3(0, head_y + 0.04, hr * 0.97))
		"schoolkid":
			# Black cap with forward brim
			add_sph(body_st, hr * 1.05, 8, COL_CAP_DARK, Vector3(0, head_y + hr * 0.45, -0.01), Vector3(1.02, 0.72, 1.04))
			add_box(body_st, Vector3(0.30, 0.03, 0.18), COL_CAP_DARK, Vector3(0, head_y + hr * 0.30, hr * 0.92), Vector3(0.15, 0, 0))
		"grandmother":
			# Black tarha headwrap + gold round glasses
			add_sph(body_st, hr * 1.08, 8, COL_TARHA_BLACK, Vector3(0, head_y + hr * 0.40, -0.04), Vector3(1.06, 0.85, 1.10))
			add_box(body_st, Vector3(0.42, 0.38, 0.22), COL_TARHA_BLACK, Vector3(0, head_y - 0.14, -0.14))
			for sd in [-1.0, 1.0]:
				add_torus(body_st, 0.055, 0.012, 8, 4, COL_GLASSES_GOLD, Vector3(sd * 0.085, head_y + 0.035, hr * 0.95), Vector3(PI * 0.5, 0, 0))
			add_box(body_st, Vector3(0.06, 0.012, 0.012), COL_GLASSES_GOLD, Vector3(0, head_y + 0.04, hr * 0.97))
		"tuktuk_driver":
			add_sph(body_st, hr * 1.04, 8, COL_CAP_DARK, Vector3(0, head_y + hr * 0.46, -0.02), Vector3(1.02, 0.72, 1.04))
			add_box(body_st, Vector3(0.30, 0.03, 0.18), COL_TUK_MUSTARD, Vector3(0, head_y + hr * 0.30, hr * 0.92), Vector3(0.12, 0, 0))
		"elderly_man":
			# White hair & beard + beige taqiyah
			add_sph(body_st, hr * 1.02, 8, COL_WHITE_HAIR, Vector3(0, head_y + hr * 0.36, -0.04), Vector3(1.02, 0.65, 1.02))
			add_cyl(body_st, hr * 0.88, hr * 0.94, 0.16, 8, COL_TAQIYAH_BEIGE, Vector3(0, head_y + hr * 0.76, -0.01))
			add_box(body_st, Vector3(0.22, 0.12, 0.12), COL_WHITE_HAIR, Vector3(0, head_y - hr * 0.56, hr * 0.72))
		"vip":
			# Neat combed hair + gold crown-band accent + sleek sunglasses
			add_sph(body_st, hr * 1.03, 8, COL_HAIR_EFFENDI, Vector3(0, head_y + hr * 0.52, -0.02), Vector3(1.0, 0.72, 1.02))
			add_cyl(body_st, hr * 1.07, hr * 1.09, 0.068, 10, COL_VIP_GOLD, Vector3(0, head_y + hr * 0.44, -0.01))
			for ci in 4:
				var ca := float(ci) * (PI * 0.5)
				add_box(body_st, Vector3(0.055, 0.065, 0.045), COL_SIGN_YELLOW, Vector3(sin(ca) * hr * 0.98, head_y + hr * 0.64, cos(ca) * hr * 0.98 - 0.01), Vector3(0, ca, 0))
			add_box(body_st, Vector3(0.32, 0.08, 0.04), COL_SUNGLASSES, Vector3(0, head_y + 0.035, hr * 0.96))
			add_box(body_st, Vector3(0.34, 0.02, 0.032), COL_VIP_GOLD, Vector3(0, head_y + 0.074, hr * 0.96))
		"delivery_guest":
			# Red courier helmet/cap with cream stripe and dark visor brim
			add_sph(body_st, hr * 1.08, 8, COL_CART_RED, Vector3(0, head_y + hr * 0.44, -0.01), Vector3(1.04, 0.78, 1.06))
			add_box(body_st, Vector3(0.09, 0.16, 0.36), COL_CART_CREAM, Vector3(0, head_y + hr * 0.80, -0.01))
			add_box(body_st, Vector3(0.32, 0.035, 0.18), COL_CAP_DARK, Vector3(0, head_y + hr * 0.30, hr * 0.94), Vector3(0.14, 0, 0))

	var body_mesh := finish_surface(body_st, mat)

	var arm_l_mesh: ArrayMesh
	var arm_r_mesh: ArrayMesh
	for side in [-1.0, 1.0]:
		var arm_st := begin_surface()
		add_cyl(arm_st, 0.095, 0.086, ARM_LEN * 0.55, 6, sleeve_col, Vector3(0, -ARM_LEN * 0.275, 0))
		add_cyl(arm_st, 0.07, 0.063, ARM_LEN * 0.50, 6, sleeve_col, Vector3(0, -ARM_LEN * 0.77, 0))
		add_sph(arm_st, 0.08, 6, COL_SKIN_LIGHT, Vector3(0, -ARM_LEN * 1.02, 0))
		var built_arm := finish_surface(arm_st, mat)
		if side < 0.0:
			arm_l_mesh = built_arm
		else:
			arm_r_mesh = built_arm

	return {
		"leg_l": leg_l_mesh,
		"leg_r": leg_r_mesh,
		"body": body_mesh,
		"arm_l": arm_l_mesh,
		"arm_r": arm_r_mesh,
		"scale": scale_val,
		"sit_offset_y": sit_offset_y,
		"bubble_y": (HIP_Y + head_y + hr * 1.1) * scale_val + 0.58,
	}
