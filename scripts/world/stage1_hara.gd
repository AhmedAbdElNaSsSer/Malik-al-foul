class_name Stage1Hara
extends RefCounted

## Stage 1 only: the approved Egyptian hara corner (عربية الفول).
## Two working-class brick buildings, an open baladi bakery, the ful cart,
## the taameya pan, and the closed ironing shop. Tiers 2-5 do not use this.

const FONT_TITLE_PATH := "res://assets/fonts/Lalezar-Regular.ttf"

const FACADE_Z := -1.68
const BRICK := Color("#A84B38")
const BRICK_DARK := Color("#7C382C")
const MORTAR := Color("#D9CBB8")
const PLASTER := Color("#E4D2B4")
const PLASTER_DIRT := Color("#C9B08A")
const STONE := Color("#C8BBA6")
const SHUTTER_GREEN := Color("#2E6A46")
const SHUTTER_BLUE := Color("#3C6FA8")
const IRON := Color("#2A2E32")
const WOOD := Color("#6E4630")
const WOOD_DARK := Color("#4E3122")
const WOOD_LIGHT := Color("#8C6244")
const CREAM := Color("#F3E6C8")
const INK := Color("#2A2118")
const AWN_RED := Color("#D23B32")
const AWN_WHITE := Color("#F6F1E6")
const BRASS := Color("#C6A15A")
const ASPHALT := Color("#3E4248")
const TILE_A := Color("#C4C2BC")
const TILE_B := Color("#B4B2AC")
const GROUT := Color("#8E8C86")
const SACK := Color("#C2B48A")

static var _tex_cache: Dictionary = {}


static func build(
	root: Node3D,
	matte: LowPolyBuilder,
	metal: LowPolyBuilder,
	glass: LowPolyBuilder,
	layout: Dictionary,
	assembly_tier: int = 0
) -> void:
	var bakery: Vector3 = layout.get("bakery_pos", Vector3(-2.70, 0.0, -0.82))
	var cart: Vector3 = layout.get("cart_pos", Vector3(-0.20, 0.0, -0.18))
	var taameya: Vector3 = layout.get("taameya_pos", Vector3(1.62, 0.0, -0.22))

	_build_ground(root, matte)
	_build_buildings(root, matte, metal)
	_build_bakery_shop(root, matte, metal, bakery)
	_build_wall_sign(root, matte)
	_build_cart(root, matte, metal, cart, assembly_tier)
	_build_ironing_shop(root, matte, metal)
	_build_street_lamp(matte, metal, Vector3(4.22, 0.0, -0.15))
	_build_cook(matte, taameya + Vector3(0.08, 0.0, -0.88))
	_build_ginger_cat(matte, Vector3(-2.35, 0.0, 1.85))
	_build_tuktuk(matte, metal, glass, Vector3(3.15, 0.0, 4.35))
	_build_overhead(root, matte, metal)
	_add_omni(root, "OvenFireLight", bakery + Vector3(0.15, 0.85, -0.95), Color("#FF9A3C"), 1.35, 2.4)
	_add_omni(root, "FanousLight", Vector3(0.02, 2.45, 0.95), Color("#FFC56A"), 1.05, 6.0)
	_add_omni(root, "StringLight", Vector3(0.2, 3.55, -0.35), Color("#FFE0A0"), 0.45, 7.5)


static func _build_ground(root: Node3D, matte: LowPolyBuilder) -> void:
	var tile: ImageTexture = _get_tile_tex("hara_tiles", TILE_A, TILE_B, GROUT, 8)
	# Deep sidewalk in front of both shops, plus a nearer apron that stops
	# before the rounded right-hand corner so the street can turn.
	_add_floor_quad(root, "HaraSidewalkDeep", Vector3(-0.15, 0.004, 0.22), Vector2(9.9, 3.95), tile, Vector2(8.0, 3.2))
	_add_floor_quad(root, "HaraSidewalkApron", Vector3(-1.65, 0.006, 2.72), Vector2(6.9, 1.05), tile, Vector2(5.5, 0.9))
	_add_floor_quad(root, "HaraAsphalt", Vector3(0.4, -0.02, 5.55), Vector2(16.0, 6.4), _get_asphalt_tex(), Vector2(4.0, 2.0))

	# Black-and-white curb: straight run, quarter-turn, then the right edge.
	var x: float = -5.05
	var i: int = 0
	while x < 1.65:
		var col: Color = Color("#161616") if (i % 2 == 0) else Color("#F3F3F0")
		matte.add_box_grounded(Vector3(0.34, 0.09, 0.16), col, Transform3D(Basis.IDENTITY, Vector3(x, 0.0, 3.28)))
		x += 0.34
		i += 1
	var center := Vector2(1.70, 2.20)
	var radius := 1.08
	for s: int in range(7):
		var a0: float = lerpf(PI * 0.5, 0.0, float(s) / 7.0)
		var a1: float = lerpf(PI * 0.5, 0.0, float(s + 1) / 7.0)
		var mid: float = (a0 + a1) * 0.5
		var col2: Color = Color("#161616") if (s % 2 == 0) else Color("#F3F3F0")
		var pos := Vector3(center.x + cos(mid) * radius, 0.0, center.y + sin(mid) * radius)
		var basis := Basis(Vector3.UP, -mid)
		matte.add_box_grounded(Vector3(0.30, 0.09, 0.16), col2, Transform3D(basis, pos))
	var rx: float = 2.85
	var ri: int = 0
	while rx < 4.7:
		var col3: Color = Color("#F3F3F0") if (ri % 2 == 0) else Color("#161616")
		matte.add_box_grounded(Vector3(0.34, 0.09, 0.16), col3, Transform3D(Basis.IDENTITY, Vector3(rx, 0.0, 2.18)))
		rx += 0.34
		ri += 1


static func _build_buildings(root: Node3D, matte: LowPolyBuilder, metal: LowPolyBuilder) -> void:
	_build_block(root, matte, metal, -4.40, -0.58, 7.6, 3.55, true)
	_build_block(root, matte, metal, 0.18, 4.55, 7.15, 3.40, false)
	# Narrow alley between the two blocks.
	var alley_x: float = -0.20
	matte.add_box_grounded(Vector3(0.76, 5.4, 0.28), Color("#6E6256"), Transform3D(Basis.IDENTITY, Vector3(alley_x, 0.0, FACADE_Z - 3.4)))
	matte.add_box_grounded(Vector3(0.72, 0.04, 3.3), Color("#5C564E"), Transform3D(Basis.IDENTITY, Vector3(alley_x, 0.0, FACADE_Z - 1.6)))
	_window(matte, Vector3(-3.55, 3.55, FACADE_Z + 0.04), true)
	_window(matte, Vector3(-2.35, 3.55, FACADE_Z + 0.04), true)
	_window(matte, Vector3(-1.15, 3.55, FACADE_Z + 0.04), false)
	_window(matte, Vector3(-3.45, 5.15, FACADE_Z + 0.04), true)
	_window(matte, Vector3(-1.35, 5.15, FACADE_Z + 0.04), true)
	_window(matte, Vector3(-3.35, 6.55, FACADE_Z + 0.04), false)
	_window(matte, Vector3(-1.45, 6.55, FACADE_Z + 0.04), true)
	_window(matte, Vector3(1.05, 3.45, FACADE_Z + 0.04), true)
	_window(matte, Vector3(2.35, 3.45, FACADE_Z + 0.04), false)
	_window(matte, Vector3(3.65, 3.45, FACADE_Z + 0.04), true)
	_window(matte, Vector3(1.25, 5.05, FACADE_Z + 0.04), true)
	_window(matte, Vector3(3.45, 5.05, FACADE_Z + 0.04), true)
	_window(matte, Vector3(1.35, 6.35, FACADE_Z + 0.04), true)
	_window(matte, Vector3(3.35, 6.35, FACADE_Z + 0.04), false)
	_balcony(matte, metal, -2.55, 2.72, 2.35)
	_balcony(matte, metal, -3.40, 4.55, 1.35)
	_balcony(matte, metal, 2.15, 2.62, 2.55)
	_balcony(matte, metal, 3.35, 4.42, 1.25)
	_ac_unit(matte, Vector3(-3.85, 2.55, FACADE_Z + 0.10))
	_ac_unit(matte, Vector3(-1.05, 4.35, FACADE_Z + 0.10))
	_ac_unit(matte, Vector3(1.15, 2.48, FACADE_Z + 0.10))
	_ac_unit(matte, Vector3(3.55, 4.22, FACADE_Z + 0.10))
	_satellite(metal, Vector3(3.15, 5.55, FACADE_Z + 0.18))


static func _build_block(
	root: Node3D,
	matte: LowPolyBuilder,
	_metal: LowPolyBuilder,
	x0: float,
	x1: float,
	height: float,
	depth: float,
	left_side: bool
) -> void:
	var w: float = x1 - x0
	var cx: float = (x0 + x1) * 0.5
	var cz: float = FACADE_Z - depth * 0.5
	matte.add_box_grounded(Vector3(w, height, depth), BRICK, Transform3D(Basis.IDENTITY, Vector3(cx, 0.0, cz)))
	var brick_tex: ImageTexture = _get_brick_tex()
	_add_vertical_quad(root, "Brick_%d" % int(cx * 10.0), Vector3(cx, height * 0.5, FACADE_Z + 0.012), Vector2(w, height), brick_tex, Vector2(w * 0.55, height * 0.28))
	# Weathered cement plaster: ground-floor band is drawn per shop so the
	# doorways stay open. Upper floors get broken plaster patches over brick.
	matte.add_box_centered(Vector3(w * 0.42, 1.15, 0.06), PLASTER, Transform3D(Basis.IDENTITY, Vector3(cx - w * 0.22, 4.15, FACADE_Z + 0.03)))
	matte.add_box_centered(Vector3(w * 0.28, 0.85, 0.05), PLASTER_DIRT, Transform3D(Basis.IDENTITY, Vector3(cx + w * 0.18, 5.05, FACADE_Z + 0.028)))
	# Flat cement roof and parapet. The top of the brick mass would otherwise read as a red roof.
	var roof := Color("#C9C0B2")
	matte.add_box_centered(Vector3(w + 0.06, 0.16, depth + 0.06), roof, Transform3D(Basis.IDENTITY, Vector3(cx, height - 0.02, cz)))
	matte.add_box_centered(Vector3(w + 0.1, 0.28, 0.1), PLASTER, Transform3D(Basis.IDENTITY, Vector3(cx, height + 0.08, FACADE_Z + 0.02)))
	matte.add_box_centered(Vector3(w + 0.08, 0.14, 0.18), STONE, Transform3D(Basis.IDENTITY, Vector3(cx, height - 0.22, FACADE_Z + 0.05)))
	matte.add_box_grounded(Vector3(w + 0.06, 0.32, 0.12), Color("#8E8578"), Transform3D(Basis.IDENTITY, Vector3(cx, 0.0, FACADE_Z + 0.04)))
	# Outer side wall in weathered plaster so the camera doesn't see a raw brick slab.
	var side_x: float = x0 - 0.04 if left_side else x1 + 0.04
	matte.add_box_grounded(Vector3(0.1, height, depth), PLASTER_DIRT, Transform3D(Basis.IDENTITY, Vector3(side_x, 0.0, cz)))
	var pier_x: float = x1 + 0.04 if left_side else x0 - 0.04
	matte.add_box_grounded(Vector3(0.10, height, 0.16), PLASTER_DIRT, Transform3D(Basis.IDENTITY, Vector3(pier_x, 0.0, FACADE_Z)))


static func _window(matte: LowPolyBuilder, pos: Vector3, open_shutters: bool) -> void:
	matte.add_box_centered(Vector3(0.78, 0.98, 0.08), STONE, Transform3D(Basis.IDENTITY, pos + Vector3(0.0, 0.0, -0.02)))
	matte.add_box_centered(Vector3(0.62, 0.78, 0.05), Color("#243034"), Transform3D(Basis.IDENTITY, pos + Vector3(0.0, 0.02, 0.02)))
	matte.add_box_centered(Vector3(0.70, 0.06, 0.08), STONE, Transform3D(Basis.IDENTITY, pos + Vector3(0.0, -0.46, 0.03)))
	var shutter_x: float = 0.22 if open_shutters else 0.0
	var shutter_w: float = 0.28 if open_shutters else 0.58
	for side: float in [-1.0, 1.0]:
		var sx: float = side * shutter_x
		matte.add_box_centered(Vector3(shutter_w, 0.82, 0.045), SHUTTER_GREEN, Transform3D(Basis.IDENTITY, pos + Vector3(sx, 0.02, 0.045)))
		for slat: int in range(4):
			var sy: float = -0.28 + float(slat) * 0.18
			matte.add_box_centered(Vector3(shutter_w * 0.86, 0.035, 0.03), Color("#245538"), Transform3D(Basis.IDENTITY, pos + Vector3(sx, sy, 0.065)))


static func _balcony(matte: LowPolyBuilder, metal: LowPolyBuilder, x: float, y: float, w: float) -> void:
	var z: float = FACADE_Z + 0.28
	matte.add_box_centered(Vector3(w, 0.08, 0.48), STONE, Transform3D(Basis.IDENTITY, Vector3(x, y, z)))
	matte.add_box_centered(Vector3(w, 0.06, 0.08), Color("#B7AA94"), Transform3D(Basis.IDENTITY, Vector3(x, y + 0.06, z + 0.2)))
	metal.add_box_centered(Vector3(w, 0.035, 0.03), IRON, Transform3D(Basis.IDENTITY, Vector3(x, y + 0.42, z + 0.22)))
	metal.add_box_centered(Vector3(w, 0.025, 0.025), IRON, Transform3D(Basis.IDENTITY, Vector3(x, y + 0.24, z + 0.22)))
	var posts: int = maxi(4, int(w / 0.28))
	for p: int in range(posts + 1):
		var px: float = lerpf(x - w * 0.46, x + w * 0.46, float(p) / float(posts))
		metal.add_box_centered(Vector3(0.025, 0.40, 0.025), IRON, Transform3D(Basis.IDENTITY, Vector3(px, y + 0.22, z + 0.22)))


static func _ac_unit(matte: LowPolyBuilder, pos: Vector3) -> void:
	matte.add_box_centered(Vector3(0.42, 0.28, 0.22), Color("#D9D4CC"), Transform3D(Basis.IDENTITY, pos))
	matte.add_box_centered(Vector3(0.34, 0.20, 0.04), Color("#8E979C"), Transform3D(Basis.IDENTITY, pos + Vector3(0.0, 0.0, 0.12)))
	matte.add_box_centered(Vector3(0.10, 0.06, 0.16), Color("#C5C0B8"), Transform3D(Basis.IDENTITY, pos + Vector3(0.26, -0.06, 0.0)))


static func _satellite(metal: LowPolyBuilder, pos: Vector3) -> void:
	var dish_basis := Basis(Vector3.RIGHT, 0.9) * Basis(Vector3.UP, 0.4)
	metal.add_cylinder_centered(0.28, 0.28, 0.04, 10, Color("#E4E0D8"), Transform3D(dish_basis, pos))
	metal.add_box_centered(Vector3(0.03, 0.22, 0.03), IRON, Transform3D(Basis.IDENTITY, pos + Vector3(0.0, -0.16, 0.0)))
	metal.add_box_centered(Vector3(0.08, 0.06, 0.08), Color("#C8C4BC"), Transform3D(Basis.IDENTITY, pos + Vector3(0.0, 0.02, 0.08)))


static func _build_bakery_shop(root: Node3D, matte: LowPolyBuilder, metal: LowPolyBuilder, bakery: Vector3) -> void:
	var door_w: float = 1.72
	var door_c: float = bakery.x
	# Plaster either side of the open doorway. The opening itself is a dark recess.
	matte.add_box_centered(Vector3(1.15, 2.15, 0.10), PLASTER, Transform3D(Basis.IDENTITY, Vector3(-3.85, 1.08, FACADE_Z + 0.04)))
	matte.add_box_centered(Vector3(0.85, 2.15, 0.10), PLASTER, Transform3D(Basis.IDENTITY, Vector3(-1.35, 1.08, FACADE_Z + 0.04)))
	matte.add_box_centered(Vector3(door_w, 1.85, 0.55), Color("#2A241E"), Transform3D(Basis.IDENTITY, Vector3(door_c, 0.95, FACADE_Z - 0.12)))
	# Rolled-up blue shutter above the opening.
	var roll_basis := Basis(Vector3(0, 0, 1), PI * 0.5)
	metal.add_cylinder_centered(0.16, 0.16, door_w, 10, SHUTTER_BLUE, Transform3D(roll_basis, Vector3(door_c, 1.95, FACADE_Z + 0.12)))
	metal.add_box_centered(Vector3(door_w + 0.08, 0.08, 0.10), IRON, Transform3D(Basis.IDENTITY, Vector3(door_c, 2.12, FACADE_Z + 0.10)))
	# Brick oven glowing inside, flour sacks beside it.
	matte.add_box_centered(Vector3(0.85, 0.95, 0.55), BRICK_DARK, Transform3D(Basis.IDENTITY, Vector3(door_c + 0.15, 0.7, FACADE_Z - 0.35)))
	matte.add_box_centered(Vector3(0.48, 0.42, 0.08), Color("#1A120E"), Transform3D(Basis.IDENTITY, Vector3(door_c + 0.15, 0.55, FACADE_Z - 0.08)))
	_add_emissive_box(root, "OvenFire", Vector3(0.28, 0.22, 0.08), Vector3(door_c + 0.15, 0.42, FACADE_Z - 0.02), Color("#FF8A2A"), 2.4)
	_sack(matte, Vector3(door_c - 0.55, 0.0, FACADE_Z - 0.25), 0.9)
	_sack(matte, Vector3(door_c + 0.62, 0.0, FACADE_Z - 0.35), 1.0)
	_sack(matte, Vector3(door_c + 0.58, 0.32, FACADE_Z - 0.32), 0.75)
	# Display flatbreads on the wooden counter (the counter mesh is the bakery station).
	for i: int in range(8):
		var col: int = i % 4
		var row: int = i / 4
		var bp := bakery + Vector3(-0.52 + float(col) * 0.34, 0.78, -0.08 + float(row) * 0.2)
		matte.add_cylinder_grounded(0.15, 0.15, 0.045, 8, Color("#E2B56A"), Transform3D(Basis(Vector3.UP, float(i) * 0.4), bp))
		matte.add_cylinder_grounded(0.06, 0.06, 0.012, 6, Color("#C48A42"), Transform3D(Basis.IDENTITY, bp + Vector3(0.0, 0.04, 0.0)))
	_add_sign(root, matte, Vector3(door_c, 2.48, FACADE_Z + 0.14), Vector2(2.05, 0.48), "فرن الحاج سيد", "", 42, CREAM, WOOD_DARK, INK)


static func _build_wall_sign(root: Node3D, matte: LowPolyBuilder) -> void:
	var pos := Vector3(-1.22, 2.42, FACADE_Z + 0.16)
	_add_sign(root, matte, pos, Vector2(1.55, 0.58), "صباح الفل", "", 40, Color("#F7F1E2"), Color("#D7C7A2"), Color("#1E5A38"))
	# Small flower on the viewer's left of the words.
	var flower := pos + Vector3(-0.34, -0.02, 0.05)
	matte.add_cylinder_centered(0.045, 0.045, 0.02, 6, Color("#3E8A48"), Transform3D(Basis(Vector3.RIGHT, PI * 0.5), flower + Vector3(0.0, -0.08, 0.0)))
	for p: int in range(5):
		var a: float = float(p) * TAU / 5.0
		matte.add_sphere(0.045, 6, 4, Color("#E25B78"), Vector3.ONE, Transform3D(Basis.IDENTITY, flower + Vector3(cos(a) * 0.07, sin(a) * 0.07, 0.0)))
	matte.add_sphere(0.04, 6, 4, Color("#F2C14B"), Vector3.ONE, Transform3D(Basis.IDENTITY, flower))


static func _build_cart(root: Node3D, matte: LowPolyBuilder, metal: LowPolyBuilder, origin: Vector3, assembly_tier: int) -> void:
	var xf := Transform3D(Basis.IDENTITY, origin)
	var w: float = 1.52
	var d: float = 0.78
	var h: float = 0.96
	matte.add_box_grounded(Vector3(w, h - 0.16, d), WOOD, xf * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.16, 0.0)))
	matte.add_box_grounded(Vector3(w + 0.06, 0.08, d + 0.06), WOOD_DARK, xf * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.08, 0.0)))
	matte.add_box_grounded(Vector3(w + 0.1, 0.07, d + 0.1), WOOD_LIGHT, xf * Transform3D(Basis.IDENTITY, Vector3(0.0, h - 0.02, 0.0)))
	for sx: float in [-w * 0.48, w * 0.48]:
		matte.add_box_grounded(Vector3(0.07, h, 0.07), WOOD_DARK, xf * Transform3D(Basis.IDENTITY, Vector3(sx, 0.0, d * 0.42)))
		matte.add_box_grounded(Vector3(0.07, h, 0.07), WOOD_DARK, xf * Transform3D(Basis.IDENTITY, Vector3(sx, 0.0, -d * 0.42)))
	# Wheels
	var wheel_basis := Basis(Vector3.BACK, PI * 0.5)
	for side: float in [-1.0, 1.0]:
		var wp := Vector3(side * (w * 0.5 + 0.02), 0.28, 0.02)
		metal.add_cylinder_centered(0.28, 0.28, 0.08, 10, IRON, xf * Transform3D(wheel_basis, wp))
		metal.add_cylinder_centered(0.08, 0.08, 0.1, 8, BRASS, xf * Transform3D(wheel_basis, wp))
	# Awning posts and red-white stripes. The ful pot itself is the cooking station qidra.
	for sx2: float in [-w * 0.42, w * 0.42]:
		for sz: float in [-d * 0.36, d * 0.36]:
			metal.add_cylinder_grounded(0.02, 0.025, 1.05, 6, BRASS, xf * Transform3D(Basis.IDENTITY, Vector3(sx2, h, sz)))
	var stripes: int = 7
	var sw: float = (w + 0.28) / float(stripes)
	var awn_y: float = h + 1.12
	for s: int in range(stripes):
		var sx3: float = -(w + 0.28) * 0.5 + sw * (float(s) + 0.5)
		var scol: Color = AWN_RED if (s % 2 == 0) else AWN_WHITE
		matte.add_box_centered(Vector3(sw + 0.01, 0.05, d + 0.42), scol, xf * Transform3D(Basis(Vector3.RIGHT, 0.16), Vector3(sx3, awn_y, 0.02)))
		matte.add_box_centered(Vector3(sw + 0.01, 0.16, 0.035), scol, xf * Transform3D(Basis.IDENTITY, Vector3(sx3, awn_y - 0.16, d * 0.5 + 0.2)))
	_add_sign(root, matte, origin + Vector3(0.0, 0.52, d * 0.5 + 0.06), Vector2(1.28, 0.52), "عم حسن", "فول وطعمية", 36, CREAM, WOOD_DARK, INK)
	if assembly_tier >= 1:
		metal.add_cylinder_grounded(0.1, 0.08, 0.06, 8, BRASS, xf * Transform3D(Basis.IDENTITY, Vector3(-0.48, h, -0.16)))


static func _build_ironing_shop(root: Node3D, matte: LowPolyBuilder, metal: LowPolyBuilder) -> void:
	var cx: float = 3.05
	matte.add_box_centered(Vector3(1.15, 2.15, 0.1), PLASTER, Transform3D(Basis.IDENTITY, Vector3(1.55, 1.08, FACADE_Z + 0.04)))
	matte.add_box_centered(Vector3(0.7, 2.15, 0.1), PLASTER, Transform3D(Basis.IDENTITY, Vector3(4.15, 1.08, FACADE_Z + 0.04)))
	# Closed green rolling shutter.
	matte.add_box_centered(Vector3(1.55, 1.85, 0.08), SHUTTER_GREEN, Transform3D(Basis.IDENTITY, Vector3(cx, 0.98, FACADE_Z + 0.06)))
	for slat: int in range(8):
		var sy: float = 0.22 + float(slat) * 0.2
		matte.add_box_centered(Vector3(1.5, 0.035, 0.03), Color("#245538"), Transform3D(Basis.IDENTITY, Vector3(cx, sy, FACADE_Z + 0.1)))
	metal.add_box_centered(Vector3(1.65, 0.06, 0.06), IRON, Transform3D(Basis.IDENTITY, Vector3(cx, 1.92, FACADE_Z + 0.08)))
	# Striped awning over the shutter.
	var stripes: int = 6
	var sw: float = 1.9 / float(stripes)
	for s: int in range(stripes):
		var sx: float = cx - 0.95 + sw * (float(s) + 0.5)
		var scol: Color = AWN_WHITE if (s % 2 == 0) else Color("#E7B15A")
		matte.add_box_centered(Vector3(sw + 0.01, 0.045, 0.7), scol, Transform3D(Basis(Vector3.RIGHT, 0.35), Vector3(sx, 2.15, FACADE_Z + 0.32)))
	_add_sign(root, matte, Vector3(cx, 2.62, FACADE_Z + 0.16), Vector2(1.95, 0.48), "مكوجي الأمانة", "", 38, Color("#F3E2B0"), WOOD_DARK, INK)


static func _build_street_lamp(matte: LowPolyBuilder, metal: LowPolyBuilder, pos: Vector3) -> void:
	matte.add_box_grounded(Vector3(0.28, 0.12, 0.28), Color("#9A9A96"), Transform3D(Basis.IDENTITY, pos))
	matte.add_cylinder_grounded(0.07, 0.09, 3.35, 6, Color("#C5C5C0"), Transform3D(Basis.IDENTITY, pos + Vector3(0.0, 0.12, 0.0)))
	metal.add_box_centered(Vector3(0.55, 0.08, 0.16), Color("#B0B0AA"), Transform3D(Basis.IDENTITY, pos + Vector3(0.12, 3.4, 0.18)))
	metal.add_box_centered(Vector3(0.28, 0.16, 0.28), Color("#E6E2D4"), Transform3D(Basis.IDENTITY, pos + Vector3(0.22, 3.28, 0.28)))


static func _build_cook(matte: LowPolyBuilder, origin: Vector3) -> void:
	var xf := Transform3D(Basis.IDENTITY, origin)
	var skin := Color("#E0B090")
	var shirt := Color("#F4F4F2")
	var vest := Color("#2C2C2C")
	var cap := Color("#1E1E1E")
	matte.add_box_grounded(Vector3(0.16, 0.55, 0.16), Color("#3A3A3A"), xf * Transform3D(Basis.IDENTITY, Vector3(-0.1, 0.0, 0.0)))
	matte.add_box_grounded(Vector3(0.16, 0.55, 0.16), Color("#3A3A3A"), xf * Transform3D(Basis.IDENTITY, Vector3(0.1, 0.0, 0.0)))
	matte.add_box_grounded(Vector3(0.42, 0.48, 0.24), shirt, xf * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.55, 0.0)))
	matte.add_box_grounded(Vector3(0.36, 0.32, 0.08), vest, xf * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.68, 0.12)))
	matte.add_box_grounded(Vector3(0.12, 0.42, 0.12), skin, xf * Transform3D(Basis.IDENTITY, Vector3(-0.28, 0.62, 0.12)))
	matte.add_box_grounded(Vector3(0.12, 0.42, 0.12), skin, xf * Transform3D(Basis.IDENTITY, Vector3(0.28, 0.7, 0.18)))
	matte.add_sphere(0.16, 8, 6, skin, Vector3.ONE, xf * Transform3D(Basis.IDENTITY, Vector3(0.0, 1.18, 0.02)))
	matte.add_box_centered(Vector3(0.2, 0.08, 0.2), cap, xf * Transform3D(Basis.IDENTITY, Vector3(0.0, 1.32, 0.0)))
	matte.add_box_centered(Vector3(0.05, 0.04, 0.02), Color("#1A1A1A"), xf * Transform3D(Basis.IDENTITY, Vector3(-0.05, 1.2, 0.15)))
	matte.add_box_centered(Vector3(0.05, 0.04, 0.02), Color("#1A1A1A"), xf * Transform3D(Basis.IDENTITY, Vector3(0.05, 1.2, 0.15)))


static func _build_ginger_cat(matte: LowPolyBuilder, origin: Vector3) -> void:
	var ginger := Color("#C4894E")
	var dark := Color("#8C5A30")
	var cream := Color("#F0D2A8")
	var xf := Transform3D(Basis(Vector3.UP, -0.6), origin)
	matte.add_box_grounded(Vector3(0.28, 0.16, 0.16), ginger, xf)
	matte.add_sphere(0.1, 6, 4, ginger, Vector3(1.0, 0.9, 0.9), xf * Transform3D(Basis.IDENTITY, Vector3(0.1, 0.16, 0.02)))
	matte.add_box_centered(Vector3(0.05, 0.08, 0.02), dark, xf * Transform3D(Basis.IDENTITY, Vector3(0.14, 0.24, 0.04)))
	matte.add_box_centered(Vector3(0.05, 0.08, 0.02), dark, xf * Transform3D(Basis.IDENTITY, Vector3(0.06, 0.24, 0.02)))
	matte.add_box_centered(Vector3(0.025, 0.025, 0.02), Color("#1A1A1A"), xf * Transform3D(Basis.IDENTITY, Vector3(0.12, 0.17, 0.09)))
	matte.add_sphere(0.025, 4, 3, Color("#E07A6A"), Vector3.ONE, xf * Transform3D(Basis.IDENTITY, Vector3(0.16, 0.15, 0.08)))
	matte.add_box_grounded(Vector3(0.05, 0.06, 0.08), cream, xf * Transform3D(Basis.IDENTITY, Vector3(0.08, 0.0, 0.08)))
	matte.add_box_centered(Vector3(0.14, 0.035, 0.035), dark, xf * Transform3D(Basis(Vector3.UP, 0.8), Vector3(-0.12, 0.04, -0.04)))


static func _build_tuktuk(matte: LowPolyBuilder, metal: LowPolyBuilder, glass: LowPolyBuilder, origin: Vector3) -> void:
	var basis := Basis(Vector3.UP, -0.65)
	var xf := Transform3D(basis, origin)
	var black := Color("#1C1E22")
	var yellow := Color("#F0C431")
	matte.add_box_grounded(Vector3(1.15, 0.55, 1.7), black, xf * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.28, 0.0)))
	matte.add_box_grounded(Vector3(1.18, 0.22, 1.74), yellow, xf * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.55, 0.0)))
	matte.add_box_grounded(Vector3(1.05, 0.7, 0.9), black, xf * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.78, -0.15)))
	matte.add_box_grounded(Vector3(1.12, 0.08, 1.15), black, xf * Transform3D(Basis.IDENTITY, Vector3(0.0, 1.48, -0.1)))
	glass.add_box_centered(Vector3(0.9, 0.42, 0.04), Color(0.75, 0.88, 0.92, 0.45), xf * Transform3D(Basis.IDENTITY, Vector3(0.0, 1.15, 0.32)))
	matte.add_box_centered(Vector3(0.5, 0.22, 0.08), yellow, xf * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.48, 0.86)))
	metal.add_box_centered(Vector3(0.28, 0.1, 0.08), Color("#C8C8C8"), xf * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.62, 0.88)))
	var wheel_basis := Basis(Vector3.BACK, PI * 0.5)
	metal.add_cylinder_centered(0.26, 0.26, 0.12, 8, black, xf * Transform3D(wheel_basis, Vector3(-0.58, 0.26, 0.45)))
	metal.add_cylinder_centered(0.26, 0.26, 0.12, 8, black, xf * Transform3D(wheel_basis, Vector3(0.58, 0.26, 0.45)))
	metal.add_cylinder_centered(0.24, 0.24, 0.12, 8, black, xf * Transform3D(wheel_basis, Vector3(0.0, 0.24, -0.62)))
	matte.add_box_centered(Vector3(0.08, 0.35, 0.08), black, xf * Transform3D(Basis.IDENTITY, Vector3(0.42, 0.7, 0.55)))


static func _build_overhead(root: Node3D, matte: LowPolyBuilder, metal: LowPolyBuilder) -> void:
	var a := Vector3(-3.8, 4.55, -1.15)
	var b := Vector3(3.9, 4.35, -0.85)
	var colors: Array[Color] = [
		Color("#E23B32"), Color("#F2C14E"), Color("#3C8A4A"), Color("#3A6FCB"),
		Color("#F08A2A"), Color("#E23B32"), Color("#F2C14E"), Color("#3C8A4A"),
		Color("#3A6FCB"), Color("#F4F4F4"), Color("#E23B32"),
	]
	var n: int = colors.size()
	var bulb_xforms: Array[Transform3D] = []
	for i: int in range(n):
		var t0: float = float(i) / float(n)
		var t1: float = float(i + 1) / float(n)
		var sag0: float = sin(t0 * PI) * 0.45
		var sag1: float = sin(t1 * PI) * 0.45
		var p0: Vector3 = a.lerp(b, t0) + Vector3(0.0, -sag0, 0.15)
		var p1: Vector3 = a.lerp(b, t1) + Vector3(0.0, -sag1, 0.15)
		var mid: Vector3 = (p0 + p1) * 0.5
		var tip: Vector3 = mid + Vector3(0.0, -0.32, 0.06)
		matte.add_tri_double(p0, p1, tip, colors[i])
		metal.add_box_centered(Vector3(0.025, 0.025, p0.distance_to(p1)), Color("#5A5348"), Transform3D(_align_z(p0, p1), mid))
		if i % 2 == 0:
			var bulb: Vector3 = mid + Vector3(0.0, -0.08, 0.04)
			_add_emissive_box(root, "Bulb%d" % i, Vector3(0.08, 0.08, 0.08), bulb, Color("#FFE6A8"), 1.8)
			bulb_xforms.append(Transform3D(Basis.IDENTITY, bulb))
	_spawn_halos(root, "StringHalos", bulb_xforms, 0.42, Color(1.0, 0.86, 0.55, 0.45))
	# Hanging brass fanous at the middle of the street.
	var hang := Vector3(0.02, 2.45, 0.95)
	metal.add_box_centered(Vector3(0.02, 1.35, 0.02), BRASS, Transform3D(Basis.IDENTITY, hang + Vector3(0.0, 0.85, 0.0)))
	metal.add_cylinder_centered(0.22, 0.14, 0.38, 8, BRASS, Transform3D(Basis.IDENTITY, hang))
	metal.add_cone_centered(0.16, 0.12, 6, BRASS, Transform3D(Basis.IDENTITY, hang + Vector3(0.0, 0.26, 0.0)))
	metal.add_cone_centered(0.18, 0.12, 6, Color("#8C6E32"), Transform3D(Basis(Vector3.RIGHT, PI), hang + Vector3(0.0, -0.22, 0.0)))
	_add_emissive_box(root, "FanousGlow", Vector3(0.16, 0.22, 0.16), hang, Color("#FFB84A"), 2.4)
	_spawn_halos(root, "FanousHalo", [Transform3D(Basis.IDENTITY, hang)], 0.85, Color(1.0, 0.78, 0.4, 0.55))


static func _sack(matte: LowPolyBuilder, pos: Vector3, scale_v: float) -> void:
	matte.add_box_grounded(Vector3(0.32 * scale_v, 0.28 * scale_v, 0.22 * scale_v), SACK, Transform3D(Basis.IDENTITY, pos))
	matte.add_box_grounded(Vector3(0.18 * scale_v, 0.12 * scale_v, 0.16 * scale_v), Color("#A89870"), Transform3D(Basis.IDENTITY, pos + Vector3(0.0, 0.26 * scale_v, 0.0)))


static func _add_sign(
	parent: Node3D,
	matte: LowPolyBuilder,
	center: Vector3,
	size: Vector2,
	title_text: String,
	sub_text: String,
	title_px: int,
	bg_col: Color,
	border_col: Color,
	fg_col: Color
) -> void:
	matte.add_box_centered(Vector3(size.x, size.y, 0.045), border_col, Transform3D(Basis.IDENTITY, center))
	matte.add_box_centered(Vector3(size.x - 0.06, size.y - 0.06, 0.05), bg_col, Transform3D(Basis.IDENTITY, center + Vector3(0.0, 0.0, 0.01)))
	var title_font: Font = load(FONT_TITLE_PATH) if ResourceLoader.exists(FONT_TITLE_PATH) else null
	var lbl := Label3D.new()
	lbl.text = title_text
	lbl.font = title_font
	lbl.font_size = title_px
	lbl.pixel_size = 0.0054
	lbl.modulate = fg_col
	lbl.outline_size = 0
	lbl.shaded = false
	lbl.double_sided = false
	lbl.text_direction = TextServer.DIRECTION_RTL
	lbl.language = "ar"
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var y_shift: float = size.y * 0.16 if not sub_text.is_empty() else 0.0
	lbl.position = center + Vector3(0.0, y_shift, 0.045)
	parent.add_child(lbl)
	if sub_text.is_empty():
		return
	var sub := Label3D.new()
	sub.text = sub_text
	sub.font = title_font
	sub.font_size = maxi(28, title_px - 6)
	sub.pixel_size = 0.0048
	sub.modulate = fg_col
	sub.outline_size = 0
	sub.shaded = false
	sub.double_sided = false
	sub.text_direction = TextServer.DIRECTION_RTL
	sub.language = "ar"
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.position = center + Vector3(0.0, -size.y * 0.22, 0.045)
	parent.add_child(sub)


static func _add_omni(root: Node3D, node_name: String, pos: Vector3, col: Color, energy: float, rng: float) -> void:
	var light := OmniLight3D.new()
	light.name = node_name
	light.position = pos
	light.light_color = col
	light.light_energy = energy
	light.omni_range = rng
	light.shadow_enabled = false
	root.add_child(light)


static func _add_emissive_box(root: Node3D, node_name: String, size: Vector3, pos: Vector3, col: Color, energy: float) -> void:
	var mi := MeshInstance3D.new()
	mi.name = node_name
	var box := BoxMesh.new()
	box.size = size
	mi.mesh = box
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	mat.emission_enabled = true
	mat.emission = col
	mat.emission_energy_multiplier = energy
	mat.roughness = 0.45
	mi.material_override = mat
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)


static func _add_floor_quad(root: Node3D, node_name: String, center: Vector3, size: Vector2, tex: Texture2D, uv_repeat: Vector2) -> void:
	var plane := PlaneMesh.new()
	plane.size = size
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = tex
	mat.uv1_scale = Vector3(uv_repeat.x, uv_repeat.y, 1.0)
	mat.roughness = 0.92
	mat.metallic = 0.0
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	var mi := MeshInstance3D.new()
	mi.name = node_name
	mi.mesh = plane
	mi.material_override = mat
	mi.position = center
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)


static func _add_vertical_quad(root: Node3D, node_name: String, pos: Vector3, size: Vector2, tex: Texture2D, uv_repeat: Vector2) -> void:
	var quad := QuadMesh.new()
	quad.size = size
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = tex
	mat.uv1_scale = Vector3(uv_repeat.x, uv_repeat.y, 1.0)
	mat.roughness = 0.94
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	var mi := MeshInstance3D.new()
	mi.name = node_name
	mi.mesh = quad
	mi.material_override = mat
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)


static func _spawn_halos(root: Node3D, node_name: String, xforms: Array, size: float, col: Color) -> void:
	if xforms.is_empty():
		return
	var quad := QuadMesh.new()
	quad.size = Vector2(size, size)
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = _get_halo_tex()
	mat.albedo_color = col
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = quad
	mm.instance_count = xforms.size()
	for i: int in range(xforms.size()):
		mm.set_instance_transform(i, xforms[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.name = node_name
	mmi.multimesh = mm
	mmi.material_override = mat
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mmi)


static func _align_z(p0: Vector3, p1: Vector3) -> Basis:
	var dir: Vector3 = p1 - p0
	if dir.length_squared() < 0.0001:
		return Basis.IDENTITY
	return Basis.looking_at(dir.normalized(), Vector3.UP)


static func _get_tile_tex(key: String, col_a: Color, col_b: Color, grout: Color, n: int) -> ImageTexture:
	if _tex_cache.has(key):
		return _tex_cache[key]
	var sz: int = 128
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	img.fill(grout)
	var cell: int = sz / n
	for yy: int in range(n):
		for xx: int in range(n):
			var c: Color = col_a if ((xx + yy) % 2 == 0) else col_b
			img.fill_rect(Rect2i(xx * cell + 1, yy * cell + 1, cell - 2, cell - 2), c)
	img.generate_mipmaps()
	_tex_cache[key] = ImageTexture.create_from_image(img)
	return _tex_cache[key]


static func _get_asphalt_tex() -> ImageTexture:
	if _tex_cache.has("hara_asphalt"):
		return _tex_cache["hara_asphalt"]
	var sz: int = 64
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	img.fill(ASPHALT)
	for k: int in range(18):
		var x: int = (k * 11) % sz
		var y: int = (k * 7) % sz
		img.fill_rect(Rect2i(x, y, 8, 1), Color("#4A4E54"))
	img.generate_mipmaps()
	_tex_cache["hara_asphalt"] = ImageTexture.create_from_image(img)
	return _tex_cache["hara_asphalt"]


static func _get_brick_tex() -> ImageTexture:
	if _tex_cache.has("hara_brick"):
		return _tex_cache["hara_brick"]
	var sz: int = 128
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	img.fill(MORTAR)
	var rows: int = 8
	var ch: int = sz / rows
	for j: int in range(rows):
		var y: int = j * ch
		var x_off: int = 16 if (j % 2 == 1) else 0
		for i: int in range(4):
			var x: int = (i * 32 + x_off) % sz
			var shade: Color = BRICK if ((i + j) % 3 != 0) else BRICK_DARK
			var bw: int = 28
			var draw_w: int = mini(bw, sz - x)
			img.fill_rect(Rect2i(x, y + 2, draw_w, ch - 3), shade)
	img.generate_mipmaps()
	_tex_cache["hara_brick"] = ImageTexture.create_from_image(img)
	return _tex_cache["hara_brick"]


static func _get_halo_tex() -> ImageTexture:
	if _tex_cache.has("hara_halo"):
		return _tex_cache["hara_halo"]
	var sz: int = 48
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var half: float = float(sz) * 0.5
	for y: int in range(sz):
		for x: int in range(sz):
			var d: float = Vector2(float(x) + 0.5 - half, float(y) + 0.5 - half).length() / half
			var a: float = pow(clampf(1.0 - d, 0.0, 1.0), 2.0)
			img.set_pixel(x, y, Color(1.0, 1.0, 1.0, a))
	_tex_cache["hara_halo"] = ImageTexture.create_from_image(img)
	return _tex_cache["hara_halo"]
