extends "res://scripts/world/hara_corner.gd"
## Stage 4 cutaway. Reuse the hara's local-frame primitives, street props and light batches.

const Tiles := preload("res://scripts/world/env_tiers.gd")
const SAND := "#d9ac7f"
const PLASTER := "#e8c296"
const TILE := "#efe1bc"
const TEAL := "#265653"
const RED := "#a93725"
const BRICK := ["#97432b", "#ad5332", "#bd6941", "#823e29", "#b45e3b"]
static var _cement: ImageTexture


func build(parent: Node3D, m: LowPolyBuilder, mt: LowPolyBuilder, g: LowPolyBuilder,
		layout: Dictionary, halo: Texture2D) -> void:
	root = parent
	matte = m
	metal = mt
	glass = g
	rng.seed = 3704
	_floors()
	_apartments()
	_kitchen(layout)
	_dining(layout.tables)
	_street()
	_lighting(halo)
	_no_shadow_batch("ShopDetails", paint, weathered_material())


func _cement_tile() -> Texture2D:
	if _cement:
		return _cement
	# One repeated cement tile: eight petals, ochre inlays and a quarter
	# rosette at each corner. Mipmaps keep the fine outlines stable on zoom.
	var img := Image.create(96, 96, false, Image.FORMAT_RGB8)
	for y in 96:
		for x in 96:
			var v := (Vector2(x, y) - Vector2(47.5, 47.5)) / 48.0
			var r := v.length()
			var tip := absf(cos(v.angle() * 4))
			var petal := absf(r - 0.45) + (1.0 - tip) * 0.36
			var corner := (Vector2.ONE - v.abs()).length()
			var c := Color("#efdbb9")
			if petal < 0.265:
				c = Color("#bd936a") if petal < 0.15 else Color("#826855")
				if petal < 0.105:
					c = Color("#f7e5c7")
			if r < 0.16 or absf(corner - 0.44) < 0.05 or corner < 0.24:
				c = Color("#995f43")
			if absf(r - 0.86) < 0.037 or corner < 0.13 or absf(v.x) + absf(v.y) > 1.91:
				c = Color("#506b62")
			if x < 2 or y < 2:
				c = Color("#b39676")
			img.set_pixel(x, y, c.lerp(Color("#dcbf97"), 0.19))
	img.generate_mipmaps()
	_cement = ImageTexture.create_from_image(img)
	return _cement


func _floors() -> void:
	var paving := Tiles._get_pave_tex("shop_walk", Color("#c9ae91"), Color("#a68b70"))
	Tiles._add_floor_quad(root, "Sidewalk", Vector3(0, -0.04, -6), Vector2(40, 36), paving, Vector2(14, 14))
	var clay := Tiles._get_tile_tex("shop_clay", Color("#e0bd91"), Color("#deb68a"), Color("#aa8361"), 4)
	Tiles._add_floor_quad(root, "KitchenTiles", Vector3(0, 0, -1.42), Vector2(10.9, 7.16), clay, Vector2(4.5, 3))
	Tiles._add_floor_quad(root, "CementRosettes", Vector3(0, 0, 6.005), Vector2(10.9, 7.69), _cement_tile(), Vector2(17, 12))
	var trim := Tiles._get_border_tile_tex("shop_trim", Color(TEAL), Color(RED), Color("#a47635"), Color(TILE))
	for z: float in [2.30, 9.70]:
		Tiles._add_floor_quad(root, "Border", Vector3(0, 0.006, z), Vector2(10.88, 0.28), trim, Vector2(10, 1))
	for side: int in [-1, 1]:
		Tiles._add_floor_quad(root, "SideBorder", Vector3(5.30 * side, 0.005, 6), Vector2(7.19, 0.26), trim, Vector2(7, 1))
		(root.get_child(-1) as Node3D).rotation.y = PI / 2
	var rug := Tiles._get_rug_tex("shop_kilim", Color("#b32c1c"), Color("#502b28"), Color("#eda528"), Color("#efc37f"))
	Tiles._add_floor_quad(root, "Kilim", Vector3(0, 0.012, 6.625), Vector2(8.26, 1.57), rug, Vector2.ONE)
	for side: int in [-1, 1]:
		for i in 22:
			_face(Vector3(side * 4.18, 0.013, 5.9 + i * 0.069), 0.12, 0.03, Color(CREAM), true)
		for x: float in [1.42, 3.14]:
			for j in 4:
				var a := 0.34 - j * 0.083
				_box(Vector3(side * x, 0.014 + j * 0.002, 6.625), Vector3(a * 1.48, 0.002, a * 1.48),
						[CREAM, TEAL, BRASS, RED][j], Basis(Vector3.UP, PI / 4))


func _apartments() -> void:
	frame = Transform3D(Basis.IDENTITY, Vector3(0, 0, -5.47))
	_box(Vector3(0, 6.4, -1.7), Vector3(14.2, 12.8, 3.4), "#cea074")
	for y: float in [3.67, 7.03, 10.39]:
		_box(Vector3(0, y, 0.09), Vector3(14.4, 0.17, 0.41), PLASTER)
		_box(Vector3(0, y - 0.13, 0.05), Vector3(14.3, 0.11, 0.27), "#ac7a53")
	for i in 170:
		_face(Vector3(rng.randf_range(-6.96, 6.96), rng.randi_range(1, 39) * 0.29, 0.006),
				0.33, 0.26, Color("#bb8e64" if i % 2 else "#dbad7e"))
	for row in 3:
		var y := 5.64 + row * 3.36
		for x: float in [-5.32, -1.82, 1.68, 5.18]:
			_window(x, y, true)
			if row == 0 and x < 3:
				_box(Vector3(x, y, 0.15), Vector3(1.12, 1.53, 0.04), "#312b28")
				_box(Vector3(x, y, 0.19), Vector3(0.054, 1.53, 0.05), SAND)
				_box(Vector3(x, y + 0.26, 0.19), Vector3(1.09, 0.05, 0.05), SAND)
				for s: int in [-1, 1]:
					_box(Vector3(x + s * 0.84, y, 0.1), Vector3(0.51, 1.6, 0.12), "#233f31")
					for k in 10:
						_face(Vector3(x + s * 0.84, y - 0.65 + k * 0.145, 0.169), 0.40, 0.092, Color("#486c45"))
			for k in 6:
				metal.add_torus(0.15, 0.017, 4, 8, TAU, Color(IRON),
						frame.translated_local(Vector3(x + (k - 2.5) * 0.353, y - 0.55, 0.838)))
	_ac(Vector3(-3.59, 5.95, 0))
	_ac(Vector3(3.46, 9.41, 0))
	_ac(Vector3(6.58, 6.04, 0))
	_pipe(-6.76)
	_pipe(6.94)
	var dish := Vector3(-0.35, 8.78, 0.54)
	_line(dish, dish + Vector3(0.31, -0.54, -0.46), 0.085)
	metal.add_cylinder_centered(0.48, 0.28, 0.15, 16, Color("#e8d3b4"),
			frame * Transform3D(Basis(Vector3.RIGHT, 0.99), dish))
	_line(dish + Vector3(0.22, -0.29, 0.23), dish + Vector3(-0.17, 0.24, 0.71), 0.046)
	_disc(dish + Vector3(-0.17, 0.24, 0.71), 0.08, 0.11, STEEL)
	# Sagging festoon cable in front of the lower balconies.
	var previous := Vector3.ZERO
	for i in 31:
		var t := i / 30.0
		var p := Vector3(15.3 * (t - 0.5), 7.51 - 1.91 * sin(t * PI), 1.14 + sin(t * PI) * 0.56)
		if i:
			_line(previous, p, 0.035)
		previous = p
		_line(p, p - Vector3.UP * 0.14, 0.053)
		var bulb := p - Vector3.UP * 0.20
		lights.add_sphere(0.089, 7, 4, Color("#fff7ae"), Vector3(1, 1.33, 1), frame.translated_local(bulb))
		_glow(bulb, 1.24)
	frame = Transform3D.IDENTITY


func _arch(p: Vector3, radius: float, rise: float, brick: float) -> void:
	# Radial brick joints around a recessed opening, facing the camera (+Z).
	for i in 19:
		var a := (i + 0.5) * PI / 19
		var w := Vector2(radius * sin(a), rise * cos(a))
		var center := p + Vector3(radius * cos(a), rise * sin(a), 0)
		_box(center, Vector3(brick, w.length() * PI / 19 * 0.97, brick * 1.45),
				BRICK[rng.randi_range(0, 4)], Basis(Vector3.BACK, atan2(w.x, w.y)))


func _lantern(p: Vector3, hanging := true) -> void:
	if hanging:
		_line(p, p + Vector3.UP * 0.59, 0.038)
		_line(p + Vector3.UP * 0.59, p + Vector3(0, 0.59, -0.67), 0.046)
	lights.add_cylinder_centered(0.109, 0.14, 0.35, 6, Color("#ffe684"), frame.translated_local(p))
	for i in 6:
		var a := TAU * i / 6
		_box(p + Vector3(cos(a), 0, sin(a)) * 0.134, Vector3(0.025, 0.37, 0.025), WOOD)
	for s: int in [-1, 1]:
		_disc(p + Vector3(0, s * 0.19, 0), 0.166, 0.065, BRASS, Basis.IDENTITY, 6)
	metal.add_cone_centered(0.18, 0.19, 6, Color(BRASS), frame.translated_local(p + Vector3.UP * 0.31))
	_glow(p, 1.27)


func _kitchen(layout: Dictionary) -> void:
	for side: int in [-1, 1]:
		_box(Vector3(side * 5.49, 0.82, -1.43), Vector3(0.22, 1.67, 7.14), PLASTER)
		_box(Vector3(side * 5.49, 1.66, -1.43), Vector3(0.28, 0.12, 7.14), SAND)
		# Tile returns and capped piers define the bays without closing the aisle.
		var tile := Tiles._get_tile_tex("wall_ceramic", Color("#e5cc9f"), Color("#ecd9af"), Color("#aa8a6a"), 4)
		Tiles._add_vertical_quad(root, "WallTiles", Vector3(5.37 * side, 0.69, -1.32), Vector2(6.86, 1.38),
				-side * PI / 2, tile, Vector2(5, 1))
		_box(Vector3(side * 1.47, 0.87, -4.05), Vector3(0.22, 1.74, 1.67), PLASTER)
		_box(Vector3(side * 1.47, 1.74, -4.05), Vector3(0.26, 0.09, 1.71), SAND)
		_box(Vector3(side * 1.47, 0.25, -4.05), Vector3(0.25, 0.50, 1.71), "#b77d55")
		var x := 3.42 * side
		_box(Vector3(x, 1.8, -5.20), Vector3(4.3, 3.60, 0.47), PLASTER)
		var backing := Tiles._get_pave_tex("hearth_brick", Color("#995735"), Color("#74442e"))
		Tiles._add_vertical_quad(root, "Recess", Vector3(x, 1.00, -4.95), Vector2(3.86, 2.00), 0, backing, Vector2(1.1, 1.0))
		for i in 24:
			var a := i * PI / 24
			var b := (i + 1) * PI / 24
			var p := Vector3(x, 1.97, -4.95)
			matte.add_tri(p, p + Vector3(cos(a) * 1.93, sin(a) * 1.27, 0),
					p + Vector3(cos(b) * 1.93, sin(b) * 1.27, 0), Color("#985335"), Vector3.BACK)
		_arch(Vector3(x, 1.95, -4.76), 1.91, 1.23, 0.28)
		for s: int in [-1, 1]:
			for j in 8:
				_box(Vector3(x + 1.91 * s, 0.124 + j * 0.248, -4.76), Vector3(0.27, 0.24, 0.42), BRICK[j % 5])
			_lantern(Vector3(x + 1.72 * s, 2.64, -4.36))
		_sign(Vector3(x, 3.59, -4.81), 1.98, 0.62, "الفرن" if side < 0 else "قدور الفول", CREAM, TEAL)
	_box(Vector3(0, 1.65, -5.20), Vector3(2.65, 3.30, 0.51), PLASTER)
	_arch(Vector3(0, 1.82, -4.78), 1.19, 1.06, 0.21)
	for j in 3:
		_box(Vector3(0, 0.84 + 0.57 * j, -4.73), Vector3(1.82, 0.086, 0.36), WOOD)
		for i in 5:
			_disc(Vector3((i - 2) * 0.32, 1.05 + 0.57 * j, -4.74), 0.114, 0.32,
					[OAK, CREAM, BRASS, TEAL][(i + j) % 4], Basis.IDENTITY, 8)
	_bread_oven(layout.bakery_pos)
	_ful_hearth(layout.hearth_pots)
	_frying_bays(layout)
	_service(layout.cart_pos, layout.cart_pots[0])


func _wood_table(p: Vector3, w: float, d: float) -> void:
	_box(p + Vector3.UP * 0.85, Vector3(w, 0.15, d), WOOD)
	for j in 4:
		_box(p + Vector3(0, 0.95, d * (j - 1.5) / 4), Vector3(w, 0.05, d * 0.243), "#b27742" if j % 2 else OAK)
	for side: int in [-1, 1]:
		var x := (w * 0.5 - 0.10) * side
		for s: int in [-1, 1]:
			_box(p + Vector3(x, 0.39, (d / 2 - 0.10) * s), Vector3(0.12, 0.85, 0.12), WOOD)
		_box(p + Vector3(0, 0.22, side * (d / 2 - 0.10)), Vector3(w, 0.10, 0.08), OAK)


func _bread_oven(table: Vector3) -> void:
	var fire := Vector3(-4.48, 0.68, -3.42)
	_box(fire + Vector3(0, -0.35, -0.58), Vector3(1.73, 0.69, 1.52), "#743c23")
	_box(fire + Vector3(0, 0.14, -0.63), Vector3(1.45, 0.45, 1.25), "#32190e")
	# Staggered courses follow the oven dome, with the firebox open at the front.
	for row in 6:
		var angle := (row + 0.5) * PI / 12
		var radius := 0.77 * cos(angle)
		var count := maxi(4, roundi(18 * cos(angle)))
		for i in count:
			var a := (i + 0.5 * (row % 2)) * TAU / count
			var p := fire + Vector3(radius * sin(a), 0.11 + 0.86 * sin(angle), radius * cos(a) - 0.60)
			_box(p, Vector3(TAU * radius / count, 0.22, 0.20), BRICK[(i + row * 2) % 5],
					Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, -angle))
	_disc(fire + Vector3(0, 0.075, 0.17), 0.57, 0.08, "#331609", Basis(Vector3.RIGHT, PI / 2))
	_arch(fire + Vector3(0, 0.04, 0.23), 0.68, 0.71, 0.24)
	_box(fire + Vector3(0, -0.06, 0.24), Vector3(1.73, 0.14, 0.62), "#b4673c")
	for i in 9:
		var p := fire + Vector3((i - 4) * 0.094, 0.15, 0.31)
		lights.add_cone_centered(0.11, rng.randf_range(0.28, 0.60), 5, Color("#ff6e16" if i % 2 else "#fff165"),
				Transform3D(Basis(Vector3.BACK, sin(i) * 0.29), p))
	_glow(fire + Vector3(0, 0.17, 0.49), 2.12)
	_lamp(fire + Vector3(0, 0.32, 0.53), 1.75, 1.48)
	for i in 3:
		var sack := Vector3(-3.32 + 0.67 * i, 0, -4.30)
		var h := 1.24 + 0.12 * (i % 2)
		matte.add_lathe([Vector2(0.26, 0), Vector2(0.36, 0.39), Vector2(0.31, h - 0.15),
				Vector2(0.21, h - 0.08), Vector2(0.27, h)], 10, Color("#d7b282"), Transform3D(Basis.IDENTITY, sack))
		_disc(sack + Vector3.UP * h, 0.235, 0.07, CREAM)
		_disc(sack + Vector3.UP * (h - 0.08), 0.239, 0.044, WOOD)
	# All bread on this worktop belongs to BakeryStation's live rack.
	_wood_table(table, 2.01, 1.10)
	var prep := Vector3(-3.95, 0, -1.14)
	_wood_table(prep, 2.53, 0.91)
	for i in 2:
		_bowl(prep + Vector3(-0.73 + i * 0.83, 0.99, 0), 0.37, RED if i == 0 else TEAL, CREAM)
	_disc(prep + Vector3(0.80, 1.07, 0), 0.088, 0.99, "#e4b679", Basis(Vector3.BACK, 1.57))


func _ful_hearth(pots: Array) -> void:
	_box(Vector3(3.42, 0.43, -3.94), Vector3(3.96, 0.86, 1.62), "#764833")
	_box(Vector3(3.42, 0.87, -3.94), Vector3(3.99, 0.14, 1.74), "#aa927c")
	for p: Vector3 in pots:
		for j in 3:
			_box(p + Vector3(0, -0.79 + j * 0.25, 0.82), Vector3(1.23, 0.23, 0.09), "#8c7361")
		_box(p + Vector3(0, -0.53, 0.88), Vector3(0.67, 0.49, 0.10), IRON)
		lights.add_sphere(0.16, 8, 4, Color("#ff9d24"), Vector3(1, 0.71, 0.3),
				Transform3D(Basis.IDENTITY, p + Vector3(0, -0.59, 0.94)))
		_glow(p + Vector3(0, -0.58, 0.99), 0.81)
		_brass_pot(p)
		metal.add_cylinder_centered(0.25, 0.43, 0.15, 16, Color("#ffbf42"), Transform3D(Basis.IDENTITY, p + Vector3.UP * 0.77))
		_disc(p + Vector3.UP * 0.91, 0.097, 0.14, "#a55915")


func _frying_bays(layout: Dictionary) -> void:
	var border := Tiles._get_border_tile_tex("backsplash", Color(TEAL), Color(RED), Color(BRASS), Color(CREAM))
	for bay in 2:
		var p := Vector3(3.50 if bay == 0 else 4.25, 0, -2.70 if bay == 0 else 0.24)
		var w := 3.80 if bay == 0 else 2.30
		var h := 0.41 if bay == 0 else 1.19
		_box(p + Vector3.UP * h * 0.5, Vector3(w, h, 0.17), TILE)
		_box(p + Vector3.UP * h, Vector3(w, 0.07, 0.21), OAK)
		Tiles._add_vertical_quad(root, "TileFrieze", p + Vector3(0, 0.20, 0.094), Vector2(w, 0.38), 0, border, Vector2(w, 1))
		if bay == 0:
			_sign(Vector3(2.32, 0.62, -0.54), 1.72, 0.69, "الطعمية والبطاطس", CREAM, TEAL, 0.08)
		else:
			_sign(p + Vector3(-0.18, 0.94, 0.12), 1.75, 0.62, "محطة البيض", CREAM, TEAL)
		var kind := "potato" if bay == 0 else "egg"
		if not Tiles.is_room_open(kind):
			# A small brass lock on the wall, never a purchase target on the floor.
			var lock := p + Vector3(w * 0.5 - 0.26, h - 0.22, 0.18)
			metal.add_torus(0.082, 0.026, 4, 10, TAU, Color(BRASS), Transform3D(Basis.IDENTITY, lock + Vector3.UP * 0.09))
			_box(lock, Vector3(0.24, 0.18, 0.072), BRASS)
			_box(lock + Vector3.BACK * 0.04, Vector3(0.047, 0.08, 0.01), WOOD)
	var pan: Vector3 = layout.taameya_pos
	Tiles._add_floor_quad(root, "FryerTiles", Vector3(3.47, 0.005, -1.45), Vector2(3.75, 2.51), _cement_tile(), Vector2(7, 5))
	Tiles._add_floor_quad(root, "EggTiles", Vector3(4.13, 0.005, 1.20), Vector2(2.44, 1.88), _cement_tile(), Vector2(5, 4))
	_box(pan + Vector3.UP * 0.41, Vector3(1.72, 0.82, 1.56), "#884726")
	_box(pan + Vector3.UP * 0.80, Vector3(1.76, 0.10, 1.62), "#d79955")
	_disc(pan + Vector3.UP * 0.88, 0.76, 0.19, IRON, Basis.IDENTITY, 20)
	_disc(pan + Vector3.UP * 0.977, 0.67, 0.027, "#cd8822", Basis.IDENTITY, 20)
	for i in 15:
		var a := i * 2.4
		_disc(pan + Vector3(cos(a), 0, sin(a)) * (sqrt(i) * 0.149) + Vector3.UP * 1.01, 0.10, 0.061, "#f5ba43", Basis.IDENTITY, 7)
	if Tiles.is_room_open("egg"):
		var p: Vector3 = layout.extra_stations.egg.pos + Vector3(1.32, 0, 0)
		_box(p + Vector3.UP * 0.43, Vector3(1.29, 0.86, 1.04), "#793d29")
		_box(p + Vector3.UP * 0.87, Vector3(1.29, 0.10, 1.04), IRON)
		for i in 2:
			var egg := p + Vector3(-0.32 + 0.63 * i, 0.96, 0)
			_disc(egg, 0.284, 0.09, STEEL)
			_disc(egg + Vector3.UP * 0.05, 0.213, 0.025, "#fff4cd")
			_disc(egg + Vector3.UP * 0.08, 0.093, 0.054, "#ffaf13")


func _bowl(p: Vector3, r: float, rim: String, filling: String) -> void:
	matte.add_cylinder_centered(r, r * 0.69, r * 0.45, 12, Color(rim), Transform3D(Basis.IDENTITY, p + Vector3.UP * r * 0.22))
	_disc(p + Vector3.UP * r * 0.46, r * 0.85, 0.023, filling)


func _service(counter: Vector3, pot: Vector3) -> void:
	var center := counter + Vector3(-1.47, 0, 0)
	_box(center + Vector3.UP * 0.43, Vector3(4.91, 0.93, 1.04), WOOD)
	for j in 10:
		_box(center + Vector3((j - 4.5) * 0.48, 0.43, 0.53), Vector3(0.432, 0.69, 0.05), "#994c26")
	_box(center + Vector3.UP * 0.95, Vector3(4.98, 0.13, 1.11), "#c4864a")
	_brass_pot(counter + pot)
	_disc(counter + pot + Vector3.UP * 0.70, 0.41, 0.03, "#63321b")
	_line(counter + pot + Vector3.UP * 0.67, counter + pot + Vector3(0.29, 1.40, -0.25), 0.053, BRASS)
	for j in 2:
		_bowl(center + Vector3(-0.85 + j * 0.53, 1.02, 0.01), 0.25, CREAM, TEAL if j else RED)
	var case_center := center + Vector3(1.13, 1.02, 0)
	for i in 5:
		var p := case_center + Vector3((i - 2) * 0.50, 0.05, -0.14)
		_box(p, Vector3(0.47, 0.11, 0.49), STEEL, Basis.IDENTITY, true)
		_box(p + Vector3.UP * 0.06, Vector3(0.39, 0.04, 0.41), [RED, "#57843a", "#f3c24a", "#a35323", TEAL][i])
		for j in 5:
			_disc(p + Vector3(sin(j * 2.4) * 0.12, 0.09, cos(j * 2.4) * 0.12), 0.047, 0.045, "#ebae55")
	for s: int in [-1, 1]:
		_box(case_center + Vector3(s * 1.27, 0.32, 0.51), Vector3(0.041, 0.64, 0.041), BRASS)
		_box(case_center + Vector3(0, 0.62, s * 0.51), Vector3(2.59, 0.041, 0.041), STEEL)
		_box(case_center + Vector3(s * 1.27, 0.62, 0), Vector3(0.04, 0.04, 1.04), STEEL)
	glass.add_box_centered(Vector3(2.53, 0.60, 0.022), Color(0.54, 0.87, 0.94, 0.24), Transform3D(Basis.IDENTITY, case_center + Vector3(0, 0.30, 0.51)))
	glass.add_box_centered(Vector3(2.53, 0.022, 1.02), Color(0.67, 0.92, 1, 0.21), Transform3D(Basis.IDENTITY, case_center + Vector3.UP * 0.62))


func _plant(p: Vector3) -> void:
	matte.add_cylinder_centered(0.29, 0.19, 0.52, 10, Color("#a34723"), Transform3D(Basis.IDENTITY, p + Vector3.UP * 0.26))
	_disc(p + Vector3.UP * 0.51, 0.31, 0.09, "#d16a32")
	_disc(p + Vector3.UP * 0.56, 0.256, 0.03, WOOD)
	_line(p + Vector3.UP * 0.50, p + Vector3.UP * 1.33, 0.077, WOOD)
	for j in 14:
		var a := 2.40 * j
		var axis := Vector3(sin(a), 0, cos(a))
		var start := p + Vector3.UP * (0.86 + j * 0.036)
		var peak := start + axis * 0.28 + Vector3.UP * 0.28
		var tip := start + axis * 0.57 + Vector3.UP * rng.randf_range(-0.14, 0.61)
		var offset := axis.cross(Vector3.UP) * 0.116
		var green := Color(["#456322", "#789331", "#354d25", "#94a53f"][j % 4])
		matte.add_tri_double(start, peak + offset, peak - offset, green)
		matte.add_tri_double(tip, peak - offset, peak + offset, green)


func _dining(tables: Array) -> void:
	for table: Dictionary in tables:
		var center: Vector3 = table.center
		_disc(center + Vector3.UP * 0.36, 0.13, 0.72, WOOD, Basis.IDENTITY, 8)
		_disc(center + Vector3.UP * 0.66, 0.59, 0.145, WOOD, Basis.IDENTITY, 8)
		_disc(center + Vector3.UP * 0.74, 0.56, 0.064, "#aa683a", Basis.IDENTITY, 8)
		_disc(center + Vector3.UP * 0.777, 0.43, 0.018, OAK, Basis.IDENTITY, 8)
		for j in 3:
			var a := TAU * j / 3 + center.x
			_bowl(center + Vector3(0.265 * sin(a), 0.79, 0.265 * cos(a)), 0.135, CREAM, [RED, "#dda444", TEAL][j])
		for i in table.stools.size():
			var p: Vector3 = table.stools[i]
			for j in 3:
				var a := j * TAU / 3
				var offset := Vector3(cos(a), 0, sin(a))
				_line(p + offset * 0.19, p + offset * 0.12 + Vector3.UP * 0.42, 0.061, WOOD)
			_disc(p + Vector3.UP * 0.425, 0.236, 0.11, "#b3241c" if i % 2 else "#21668b", Basis.IDENTITY, 8)
			_disc(p + Vector3.UP * 0.485, 0.106, 0.015, BRASS, Basis.IDENTITY, 8)
			_disc(p + Vector3.UP * 0.495, 0.066, 0.018, WOOD, Basis.IDENTITY, 8)
	for s: int in [-1, 1]:
		var x := s * 5.48
		_box(Vector3(x, 0.43, 5.94), Vector3(0.19, 0.89, 7.86), SAND)
		_box(Vector3(x, 0.91, 5.94), Vector3(0.25, 0.086, 7.86), WOOD)
		for z: float in [2.56, 6.45, 9.31]:
			_plant(Vector3(s * 5.00, 0, z))
		var mid := Vector3(3.47 * s, 0, 9.85)
		for h: float in [0.15, 0.76]:
			_box(mid + Vector3.UP * h, Vector3(4, 0.13, 0.17), WOOD)
		for i in 16:
			var post := mid + Vector3((i - 7.5) * 0.244, 0.44, 0)
			_box(post, Vector3(0.086, 0.62, 0.086), OAK)
			_disc(post, 0.084, 0.21, OAK, Basis.IDENTITY, 6)
		for end: int in [-1, 1]:
			var pillar := mid + Vector3(1.96 * end, 0, 0)
			_box(pillar + Vector3.UP * 0.48, Vector3(0.29, 0.96, 0.29), PLASTER)
			_box(pillar + Vector3.UP * 0.98, Vector3(0.36, 0.11, 0.36), WOOD)


func _street() -> void:
	_box(Vector3(0, -0.36, 19.98), Vector3(44, 0.29, 16), "#494242")
	for i in range(-17, 18):
		_box(Vector3(i * 0.68, -0.14, 11.99), Vector3(0.66, 0.22, 0.25), "#c5ab90")
		_box(Vector3(i * 2.62, -0.208, 15.55), Vector3(1.45, 0.012, 0.13), "#e3d3b7")
	var lamp := Vector3(-5.38, 0, 11.42)
	_disc(lamp + Vector3.UP * 0.28, 0.15, 0.57, IRON)
	_disc(lamp + Vector3.UP * 1.31, 0.062, 2.62, IRON)
	_lantern(lamp + Vector3.UP * 2.83, false)
	var bench := Vector3(-3.13, 0, 10.68)
	for i in 3:
		_box(bench + Vector3(0, 0.48, (i - 1) * 0.16), Vector3(1.65, 0.083, 0.134), OAK)
		_box(bench + Vector3(0, 0.69 + i * 0.148, -0.21), Vector3(1.65, 0.12, 0.083), OAK)
	for s: int in [-1, 1]:
		_box(bench + Vector3(s * 0.63, 0.53, -0.21), Vector3(0.072, 1.06, 0.072), IRON)
		_box(bench + Vector3(s * 0.63, 0.23, 0.20), Vector3(0.072, 0.48, 0.072), IRON)
	var stand := Vector3(4.45, 0, 10.61)
	_box(stand + Vector3.UP * 0.37, Vector3(1.52, 0.74, 0.65), WOOD)
	for i in 3:
		var crate := stand + Vector3((i - 1) * 0.493, 0.76, 0)
		_box(crate, Vector3(0.46, 0.22, 0.63), OAK)
		for j in 6:
			matte.add_sphere(0.102, 6, 4, Color([RED, "#779130", "#ff9322"][i]), Vector3.ONE,
					Transform3D(Basis.IDENTITY, crate + Vector3(j % 2 * 0.20 - 0.10, 0.14, (j / 2 - 1) * 0.19)))
	frame = Transform3D(Basis(Vector3.UP, -0.37).scaled(Vector3.ONE * 1.19), Vector3(2.56, 0, 11.12))
	_cat()
	frame = Transform3D(Basis(Vector3.UP, -1.08).scaled(Vector3.ONE * 0.88), Vector3(-4.48, -0.21, 13.67))
	_tuktuk()
	_box(Vector3(0, 2.11, -0.22), Vector3(1.59, 0.20, 2.50), "#ffb91b")
	_box(Vector3(0, 2.22, -0.22), Vector3(1.44, 0.072, 2.34), "#ffc535")
