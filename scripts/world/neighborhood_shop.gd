extends "res://scripts/world/hara_corner.gd"
## Neighborhood cutaway. Stage 5 adds the tiled restaurant and counter-end torshi.

const Tiles := preload("res://scripts/world/env_tiers.gd")
const SAND := "#d9ac7f"
const PLASTER := "#f4d7ac"
const TILE := "#efe1bc"
const TEAL := "#265653"
const RED := "#a93725"
const BRICK := ["#97432b", "#ad5332", "#bd6941", "#823e29", "#b45e3b"]
static var _cement: ImageTexture
static var _ceramic: ImageTexture
static var _zellige: ImageTexture
var _restaurant := false


func build(parent: Node3D, m: LowPolyBuilder, mt: LowPolyBuilder, g: LowPolyBuilder,
		layout: Dictionary, halo: Texture2D) -> void:
	root = parent
	matte = m
	metal = mt
	glass = g
	_restaurant = layout.stage == 5
	rng.seed = 3704
	_floors()
	_apartments()
	_kitchen(layout)
	_dining(layout.tables)
	if _restaurant:
		_flowers(Vector3(-7.03, -0.03, 11.26))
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
	var rug := Tiles._get_rug_tex("shop_kilim", Color("#962a1f"), Color("#502b28"), Color("#d99c36"), Color("#efc37f"))
	Tiles._add_floor_quad(root, "Kilim", Vector3(0, 0.012, 6.625), Vector2(8.26, 1.57), rug, Vector2.ONE)
	for side: int in [-1, 1]:
		for i in 22:
			_face(Vector3(side * 4.18, 0.013, 5.9 + i * 0.069), 0.12, 0.03, Color(CREAM), true)
		for x: float in [1.14, 2.24, 3.36]:
			for j in 4:
				var a := 0.32 - j * 0.075
				_box(Vector3(side * x, 0.014 + j * 0.002, 6.625), Vector3(a * 1.48, 0.002, a * 1.48),
						["#e6b065", "#422d2c", TEAL, "#ecb65b"][j], Basis(Vector3.UP, PI / 4))
		for i in 15:
			_box(Vector3((i - 7) * 0.51, 0.016, 6.625 + side * 0.51), Vector3(0.068, 0.002, 0.068),
					"#efc37f", Basis(Vector3.UP, PI / 4))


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


func _mosaic() -> Texture2D:
	if _zellige:
		return _zellige
	# Interlocking eight-point stars, copper crosses and turquoise corner
	# rosettes. Fold the tile into octants for continuous diagonal grout.
	var img := Image.create(96, 96, false, Image.FORMAT_RGB8)
	for y in 96:
		for x in 96:
			var v := ((Vector2(x, y) - Vector2(47.5, 47.5)) / 48.0).abs()
			var u := maxf(v.x, v.y)
			var w := minf(v.x, v.y)
			var star := v.length() + 0.11 * cos(8.0 * v.angle())
			var corner := (Vector2.ONE - v).length()
			var c := Color("#fff1cf")
			if star < 0.54:
				c = Color("#19435c" if star > 0.38 else "#308785")
				if v.length() < 0.21:
					c = Color("#fcd47a")
			elif corner < 0.41:
				c = Color("#b65830" if corner > 0.21 else "#73321e")
			elif 1.0 - u + w < 0.37:
				c = Color("#c48839")
			elif absf(u - w) < 0.09 and u > 0.45:
				c = Color("#29736e")
			img.set_pixel(x, y, c)
	img.generate_mipmaps()
	_zellige = ImageTexture.create_from_image(img)
	return _zellige


func _arch(p: Vector3, radius: float, rise: float, brick: float) -> void:
	# Radial brick joints around a recessed opening, facing the camera (+Z).
	for i in 19:
		var a := (i + 0.5) * PI / 19
		var w := Vector2(radius * sin(a), rise * cos(a))
		var center := p + Vector3(radius * cos(a), rise * sin(a), 0)
		_box(center, Vector3(brick, w.length() * PI / 19 * 0.97, brick * 1.45),
				BRICK[rng.randi_range(0, 4)], Basis(Vector3.BACK, atan2(w.x, w.y)))
		if _restaurant and radius > 1.0 and p.x <= 0:
			var tilt := Basis(Vector3.BACK, atan2(w.x, w.y))
			var trim := center + tilt * Vector3(-0.164, 0, -0.045)
			_box(trim, Vector3(0.13, w.length() * PI / 19, 0.16), TILE, tilt)
			_box(trim + Vector3.BACK * 0.082, Vector3(0.087, 0.087, 0.013),
					TEAL if i % 2 else RED, tilt * Basis(Vector3.BACK, PI / 4))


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
	var tile := Tiles._get_tile_tex("wall_ceramic", Color("#e5cc9f"), Color("#ecd9af"), Color("#aa8a6a"), 4)
	var backing := Tiles._get_pave_tex("hearth_brick", Color("#995735"), Color("#74442e"))
	for side: int in [-1, 1]:
		_box(Vector3(side * 5.49, 0.82, -1.43), Vector3(0.22, 1.67, 7.14), PLASTER)
		_box(Vector3(side * 5.49, 1.66, -1.43), Vector3(0.28, 0.12, 7.14), TILE)
		Tiles._add_vertical_quad(root, "WallTiles", Vector3(5.37 * side, 0.69, -1.32), Vector2(6.86, 1.38),
				-side * PI / 2, tile, Vector2(5, 1))
		var pier := Vector3(side * 1.61, 0, -3.86)
		_box(pier + Vector3.UP * 0.94, Vector3(0.22, 1.88, 2.34), PLASTER)
		_box(pier + Vector3.UP * 1.88, Vector3(0.26, 0.09, 2.37), TILE)
		_box(pier + Vector3.UP * 0.30, Vector3(0.25, 0.60, 2.37), "#b77d55")
		Tiles._add_vertical_quad(root, "PierTiles", pier + Vector3(0, 0.59, 1.19), Vector2(0.25, 1.18), 0, _ceramic_tile(), Vector2(1, 4))
		var x := 3.52 * side
		_box(Vector3(x, 1.83, -5.20), Vector3(4.12, 3.66, 0.47), PLASTER)
		if side > 0:
			Tiles._add_vertical_quad(root, "Recess", Vector3(x, 1.00, -4.95), Vector2(3.64, 2.00), 0, backing, Vector2(1.1, 1.0))
		elif _restaurant:
			Tiles._add_vertical_quad(root, "BakeryMosaic", Vector3(x, 1.79, -4.93), Vector2(3.73, 3.58), 0, _mosaic(), Vector2(10, 8))
		for i in 24:
			var a := i * PI / 24
			var b := (i + 1) * PI / 24
			var p := Vector3(x, 1.97, -4.95)
			matte.add_tri(p, p + Vector3(cos(a) * 1.82, sin(a) * 1.27, 0),
					p + Vector3(cos(b) * 1.82, sin(b) * 1.27, 0), Color("#985335" if side > 0 else "#ebc79b"), Vector3.BACK)
		_arch(Vector3(x, 1.95, -4.76), 1.82, 1.23, 0.24)
		for s: int in [-1, 1]:
			for j in 8:
				_box(Vector3(x + 1.82 * s, 0.124 + j * 0.248, -4.76), Vector3(0.23, 0.24, 0.38), BRICK[j % 5])
			if side > 0 or s > 0:
				_lantern(Vector3(x + 1.58 * s, 2.74, -4.29))
	_box(Vector3(0, 3.64, -5.04), Vector3(11.24, 0.13, 0.76), TILE)
	_middle_arch()
	_bread_oven(layout.bakery_pos)
	_bakery_partition()
	_ful_hearth(layout.hearth_pots)
	_frying_bays(layout)
	_service(layout.cart_pos, layout.cart_pots[0], layout.get("counter_extension", 0.0))
	if _restaurant and Tiles.is_room_open("pickles"):
		_torshi(layout.extra_stations.pickles.pos + Vector3.UP * 1.015)


func _middle_arch() -> void:
	# Leave the opening clear all the way to the recessed rear wall.
	_box(Vector3(0, 1.82, -5.39), Vector3(3.16, 3.64, 0.14), PLASTER)
	if _restaurant:
		Tiles._add_vertical_quad(root, "CupboardMosaic", Vector3(0, 1.8, -5.30), Vector2(3.16, 3.60), 0, _mosaic(), Vector2(8, 8))
		for side: int in [-1, 1]:
			Tiles._add_vertical_quad(root, "TileReturn", Vector3(side * 1.49, 1.10, -4.90),
					Vector2(0.77, 2.20), -side * PI / 2, _mosaic(), Vector2(2, 6))
			_basket(Vector3(side * 1.03, 0, -4.68))
	var spring := Vector3(0, 2.20, -4.51)
	for i in 20:
		var a := i * PI / 20
		var b := (i + 1) * PI / 20
		var left := spring + Vector3(1.61 * cos(a), 1.21 * sin(a), 0)
		var right := spring + Vector3(1.61 * cos(b), 1.21 * sin(b), 0)
		var top := Vector3(left.x, 3.65, left.z)
		matte.add_tri_double(left, right, top, Color(PLASTER))
		matte.add_tri_double(top, right, Vector3(right.x, top.y, top.z), Color(PLASTER))
	_box(Vector3(0, 3.59, -4.79), Vector3(3.27, 0.17, 0.64), TILE)
	_arch(spring, 1.61, 1.21, 0.215)
	for s: int in [-1, 1]:
		for j in 9:
			_box(Vector3(s * 1.61, 0.122 + 0.244 * j, spring.z), Vector3(0.23, 0.24, 0.32), BRICK[j % 5])
	# Enclose the existing discard point in the lower cupboard of the shelf.
	_box(Vector3(0, 0.515, -4.84), Vector3(1.18, 1.03, 0.84), WOOD)
	for s: int in [-1, 1]:
		_box(Vector3(0.28 * s, 0.49, -4.40), Vector3(0.50, 0.79, 0.07), OAK)
		_disc(Vector3(0.12 * s, 0.64, -4.34), 0.05, 0.09, BRASS, Basis(Vector3.RIGHT, PI / 2))
		_box(Vector3(s * 0.55, 1.27, -4.88), Vector3(0.08, 0.51, 0.67), WOOD)
	for j in 2:
		_box(Vector3(0, 1.03 + j * 0.49, -4.84), Vector3(1.25, 0.09, 0.88), OAK)
		for i in 3:
			_bowl(Vector3((i - 1) * 0.34, 1.08 + j * 0.49, -4.65), 0.156, [TEAL, BRASS, RED][i], CREAM)


func _basket(p: Vector3) -> void:
	var base := Transform3D(Basis.IDENTITY, p)
	matte.add_lathe([Vector2(0.21, 0), Vector2(0.31, 0.36), Vector2(0.29, 0.62),
			Vector2(0.25, 0.62), Vector2(0.20, 0.13)], 16, Color("#aa6934"), base)
	_disc(p + Vector3.UP * 0.12, 0.21, 0.03, WOOD)
	for j in 10:
		var h := 0.07 + j * 0.061
		var r := minf(0.22 + h * 0.26, 0.33 - h * 0.056)
		matte.add_torus(r, 0.022 if j < 9 else 0.038, 4, 16, TAU,
				Color("#dfaa61" if j % 2 else "#c08b49"), base * Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3.UP * h))
	for i in 14:
		var spoke := Vector3(cos(i * TAU / 14), 0, sin(i * TAU / 14))
		_line(p + spoke * 0.22, p + spoke * 0.31 + Vector3.UP * 0.57, 0.031, "#eeb974")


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
	var fire := Vector3(-4.48, 0.84, -3.55)
	_box(fire + Vector3(0, -0.42, -0.58), Vector3(1.73, 0.84, 1.52), "#743c23")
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
	for i in 7:
		var p := fire + Vector3((i - 3) * 0.088, 0.15, 0.31)
		lights.add_cone_centered(0.096, rng.randf_range(0.25, 0.51), 5, Color("#ff6e16" if i % 2 else "#fff165"),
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
	if _restaurant:
		for j in 4:
			_box(table + Vector3(0, 0.23, (j - 1.5) * 0.27), Vector3(1.99, 0.09, 0.26), OAK if j % 2 else "#b27742")
		_box(table + Vector3(0, 0.24, 0.55), Vector3(2.02, 0.14, 0.05), WOOD)
	var prep := Vector3(-3.95, 0, -1.49)
	_wood_table(prep, 2.53, 0.91)
	for i in 2:
		_bowl(prep + Vector3(-0.73 + i * 0.83, 0.99, 0), 0.37, RED if i == 0 else TEAL, CREAM if i == 0 else "#efb93f")
	_disc(prep + Vector3(0.80, 1.07, 0), 0.088, 0.99, "#e4b679", Basis(Vector3.BACK, 1.57))


func _bakery_partition() -> void:
	# Straight jambs and a real opening down to the staff side of the counter.
	var door := Vector3(-4.09, 1.00, -0.36)
	for side: int in [-1, 1]:
		var width := 0.65 if side < 0 else 1.62
		var mid := Vector3(door.x + side * (0.67 + width / 2), 0.865, door.z)
		_box(mid, Vector3(width, 1.73, 0.21), PLASTER)
		for j in 5:
			_box(door + Vector3(0.65 * side, -0.90 + j * 0.20, 0.08), Vector3(0.115, 0.19, 0.22), BRICK[j % 5])
	_arch(door + Vector3.BACK * 0.08, 0.65, 0.59, 0.13)
	for i in 18:
		var dx := (i - 8.5) / 9.0
		var h := 0.73 - 0.59 * sqrt(1.0 - dx * dx)
		_box(door + Vector3(dx * 0.67, 0.73 - h * 0.5, 0), Vector3(0.076, h, 0.21), PLASTER)
	_box(Vector3(-3.60, 1.75, -0.36), Vector3(3.65, 0.09, 0.27), TILE)
	_box(Vector3(-1.90, 0.87, -0.76), Vector3(0.20, 1.75, 0.76), PLASTER)
	_box(Vector3(-1.90, 1.75, -0.76), Vector3(0.27, 0.09, 0.82), TILE)
	var rack := Vector3(-2.61, 0, -0.04)
	for s: int in [-1, 1]:
		_box(rack + Vector3(s * 0.54, 0.58, 0), Vector3(0.08, 1.16, 0.46), WOOD)
	for row in 2:
		var shelf := rack + Vector3.UP * (0.30 + 0.57 * row)
		_box(shelf, Vector3(1.16, 0.09, 0.48), OAK)
		for i in 3:
			var jar := shelf + Vector3((i - 1) * 0.34, 0.22, 0)
			_disc(jar, 0.15, 0.36, [RED, "#7c862e", "#e6ac35", TEAL, CREAM, "#975328"][i + row * 3])
			_disc(jar + Vector3.UP * 0.19, 0.14, 0.064, BRASS)
			_disc(jar, 0.154, 0.085, TILE)


func _ful_hearth(pots: Array) -> void:
	_box(Vector3(3.49, 0.57, -4.18), Vector3(3.75, 1.14, 1.34), "#aaa59d")
	_box(Vector3(3.49, 1.16, -4.18), Vector3(3.84, 0.16, 1.47), "#d0ccc1")
	_box(Vector3(3.49, 0.11, -3.49), Vector3(3.76, 0.17, 0.13), "#7e7367")
	for i in 4:
		var grate := Vector3(2.10 + i * 0.93, 0.66, -3.49)
		_box(grate + Vector3.DOWN * 0.11, Vector3(0.59, 0.29, 0.05), "#2a201d")
		_disc(grate, 0.292, 0.06, "#2a201d", Basis(Vector3.RIGHT, PI / 2), 16)
		for j in 9:
			var a := (j + 0.5) * PI / 9
			_box(grate + Vector3(0.33 * cos(a), 0.33 * sin(a), 0.04), Vector3(0.085, 0.114, 0.09), "#827a71", Basis(Vector3.BACK, a))
		for s: int in [-1, 1]:
			_box(grate + Vector3(0.33 * s, -0.13, 0.04), Vector3(0.085, 0.26, 0.09), "#827a71")
		for j in 5:
			lights.add_cone_centered(0.078, 0.18 + (j % 2) * 0.12, 5, Color("#ff9928"),
					Transform3D(Basis.IDENTITY, grate + Vector3((j - 2) * 0.081, -0.08, 0.09)))
		_glow(grate + Vector3(0, -0.06, 0.14), 0.60)
	var bowl := Vector3(2.10, 1.24, -4.18)
	_bowl(bowl, 0.43, "#c47134", RED)
	for j in 19:
		_disc(bowl + Vector3(sin(j * 2.4) * sqrt(j) * 0.072, 0.20, cos(j * 2.4) * sqrt(j) * 0.072),
				0.052, 0.05, ["#ff9738", "#9e3419", "#d95517"][j % 3], Basis.IDENTITY, 6)
	for p: Vector3 in pots:
		frame = Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * 0.88), p)
		_brass_pot(Vector3.ZERO)
		metal.add_cylinder_centered(0.25, 0.43, 0.15, 16, Color("#ffbf42"), frame.translated_local(Vector3.UP * 0.77))
		_disc(Vector3.UP * 0.91, 0.097, 0.14, "#a55915")
	frame = Transform3D.IDENTITY


func _ceramic_tile() -> Texture2D:
	if _ceramic:
		return _ceramic
	# Eight-point glazed stars, with ochre petals in the gaps between tiles.
	var img := Image.create(96, 96, false, Image.FORMAT_RGB8)
	for y in 96:
		for x in 96:
			var v := ((Vector2(x, y) - Vector2(47.5, 47.5)) / 48.0).abs()
			var star := minf(maxf(v.x, v.y), (v.x + v.y) * 0.7071)
			var c := Color(TILE)
			if star < 0.67:
				c = Color("#255456" if star > 0.51 else "#da9a46")
			if star < 0.35:
				c = Color("#f9ebca" if star > 0.19 else "#953828")
			if (v - Vector2.ONE).length() < 0.42:
				c = Color("#ae5932")
			if maxf(v.x, v.y) > 0.94:
				c = Color("#4a746c")
			img.set_pixel(x, y, c)
	img.generate_mipmaps()
	_ceramic = ImageTexture.create_from_image(img)
	return _ceramic


func _tile_wall(label: String, z: float, height: float) -> void:
	var p := Vector3(3.51, height / 2, z)
	_box(p, Vector3(3.74, height, 0.17), TILE)
	_box(Vector3(p.x, height, z), Vector3(3.79, 0.085, 0.24), "#ae6738")
	_box(Vector3(p.x, height - 0.083, z), Vector3(3.75, 0.055, 0.20), TEAL)
	Tiles._add_vertical_quad(root, label, p + Vector3.BACK * 0.089, Vector2(3.74, height - 0.13),
			0, _ceramic_tile(), Vector2(10, 2))


func _frying_bays(layout: Dictionary) -> void:
	# One continuous terracotta floor. No borders, fixtures or plaques for
	# unbought stations; the front row stays plain kitchen tile.
	var clay := Tiles._get_tile_tex("shop_fryer", Color("#bf5840"), Color("#9b3f2d"), Color("#da7757"), 4)
	Tiles._add_floor_quad(root, "FryerTiles", Vector3(3.50, 0.005, -1.47), Vector2(3.76, 3.28), clay, Vector2(3, 2.6))
	_tile_wall("FryerSplash", -2.68, 0.57)
	Tiles._add_vertical_quad(root, "FryerReturn", Vector3(5.35, 0.46, -1.39), Vector2(3.02, 0.92),
			-PI / 2, _ceramic_tile(), Vector2(8, 2))
	_taameya_fryer(layout.taameya_pos)
	if Tiles.is_room_open("potato"):
		_potato_fryer(layout.extra_stations.potato.pos)
	if Tiles.is_room_open("egg"):
		_egg_range(layout.extra_stations.egg.pos)


func _fryer_counter(p: Vector3, width: float) -> void:
	_box(p + Vector3.UP * 0.39, Vector3(width - 0.07, 0.78, 1.18), "#8c979a", Basis.IDENTITY, true)
	_box(p + Vector3.UP * 0.81, Vector3(width, 0.12, 1.22), "#c8caca", Basis.IDENTITY, true)
	_box(p + Vector3(0, 0.98, -0.58), Vector3(width - 0.05, 0.33, 0.11), STEEL, Basis.IDENTITY, true)
	for side: int in [-1, 1]:
		_disc(p + Vector3(side * 0.46, 0.62, 0.66), 0.089, 0.085, IRON, Basis(Vector3.RIGHT, PI / 2))


func _taameya_fryer(p: Vector3) -> void:
	_fryer_counter(p, 1.76)
	# A rolled steel lip around the oil, with the live SizzleBatch above the centre.
	var pan := p + Vector3(-0.10, 0, 0.04)
	metal.add_lathe([Vector2(0.53, 0.86), Vector2(0.55, 0.97), Vector2(0.54, 1.00),
			Vector2(0.48, 1.00), Vector2(0.47, 0.88)], 32, Color("#e0e5e5"), Transform3D(Basis.IDENTITY, pan))
	_disc(pan + Vector3.UP * 0.91, 0.477, 0.06, "#c87816", Basis.IDENTITY, 32)
	for i in 10:
		var angle := TAU * i / 10
		var patty := pan + Vector3(cos(angle) * 0.35, 0.95, sin(angle) * 0.35)
		_disc(patty, 0.098, 0.07, ["#e5ac35", "#a5a438", "#f5c54a"][i % 3], Basis.IDENTITY, 9)
		_disc(patty + Vector3(0.025, 0.039, -0.02), 0.042, 0.012, "#788334", Basis.IDENTITY, 6)
		_disc(patty + Vector3(-0.08, 0, 0.07), 0.024, 0.03, "#ffecaa", Basis.IDENTITY, 6)
	# Ribbed draining tray on the right.
	var tray := p + Vector3(0.65, 0.90, 0.04)
	_box(tray, Vector3(0.36, 0.07, 0.96), "#788588", Basis.IDENTITY, true)
	for side: int in [-1, 1]:
		_box(tray + Vector3(side * 0.17, 0.05, 0), Vector3(0.035, 0.12, 0.96), STEEL, Basis.IDENTITY, true)
		_box(tray + Vector3(0, 0.05, side * 0.46), Vector3(0.36, 0.12, 0.04), STEEL, Basis.IDENTITY, true)
	for i in 7:
		_box(tray + Vector3(0, 0.05, (i - 3) * 0.12), Vector3(0.31, 0.035, 0.044), "#dce2e2", Basis.IDENTITY, true)


func _potato_fryer(p: Vector3) -> void:
	_fryer_counter(p, 1.98)
	var steel := "#c8caca"
	for side: int in [-1, 1]:
		var tray := p + Vector3(side * 0.46, 0.89, 0)
		_box(tray, Vector3(0.83, 0.055, 0.91), "#555653" if side < 0 else "#a7a8a1")
		for s: int in [-1, 1]:
			_box(tray + Vector3(s * 0.405, 0.085, 0), Vector3(0.042, 0.17, 0.95), steel, Basis.IDENTITY, true)
			_box(tray + Vector3(0, 0.085, s * 0.45), Vector3(0.84, 0.17, 0.045), steel, Basis.IDENTITY, true)
		for j in 23:
			var fry := tray + Vector3((j % 5 - 2) * 0.131, 0.17 + 0.04 * (j % 3), (j / 5 - 2) * 0.146)
			_box(fry, Vector3(0.065, 0.068, 0.31), ["#ffba23", "#fbe067", "#ee941c"][j % 3],
					Basis(Vector3.UP, sin(j * 2.4)) * Basis(Vector3.RIGHT, 0.47 * cos(j)))
	var basket := p + Vector3(-0.46, 1.12, 0.46)
	for i in 9:
		_box(basket + Vector3((i - 4) * 0.10, -0.059, 0), Vector3(0.023, 0.25, 0.03), steel)
	_box(basket, Vector3(0.84, 0.035, 0.046), steel)
	_box(basket + Vector3(0, 0, 0.225), Vector3(0.10, 0.085, 0.48), IRON)


func _sunny_egg(p: Vector3, r: float) -> void:
	_disc(p, r, 0.042, "#fffae9", Basis.IDENTITY, 12)
	_disc(p + Vector3(0.055, 0, 0.035), r * 0.86, 0.04, "#fff7e3")
	matte.add_sphere(r * 0.49, 10, 5, Color("#ffa410"), Vector3(1, 0.60, 1),
			Transform3D(Basis.IDENTITY, p + Vector3.UP * 0.026))


func _egg_range(p: Vector3) -> void:
	_tile_wall("EggSplash", 0.26, 1.16)
	_tile_wall("EggFront", 2.06, 0.76)
	_box(p + Vector3(0.98, 0.37, 0), Vector3(3.68, 0.97, 1.35), "#855136")
	_box(p + Vector3(0.98, 0.85, 0), Vector3(3.69, 0.12, 1.35), "#cec4ad")
	var skillet := p + Vector3(0, 0.975, 0.07)
	_disc(skillet, 0.667, 0.13, IRON, Basis.IDENTITY, 24)
	_disc(skillet + Vector3.UP * 0.069, 0.603, 0.018, "#725137", Basis.IDENTITY, 24)
	for s: int in [-1, 1]:
		_box(skillet + Vector3(s * 0.715, 0, 0), Vector3(0.24, 0.089, 0.12), IRON)
	for i in 4:
		var a := i * PI / 2 + 0.48
		_sunny_egg(skillet + Vector3(0.333 * cos(a), 0.10, 0.333 * sin(a)), 0.218)
	_box(p + Vector3(1.84, 0.975, 0), Vector3(1.86, 0.15, 1.12), STEEL, Basis.IDENTITY, true)
	for i in 2:
		var burner := p + Vector3(1.40 + 0.88 * i, 1.085, 0.08)
		_disc(burner, 0.395, 0.078, "#1e2324", Basis.IDENTITY, 16)
		_disc(burner + Vector3.UP * 0.086, 0.349, 0.087, "#363235", Basis.IDENTITY, 16)
		_box(burner + Vector3(0.169, 0.104, -0.406), Vector3(0.083, 0.088, 0.46), IRON, Basis(Vector3.UP, -0.39))
		_sunny_egg(burner + Vector3.UP * 0.15, 0.218)


func _bowl(p: Vector3, r: float, rim: String, filling: String) -> void:
	matte.add_cylinder_centered(r, r * 0.69, r * 0.45, 12, Color(rim), Transform3D(Basis.IDENTITY, p + Vector3.UP * r * 0.22))
	_disc(p + Vector3.UP * r * 0.46, r * 0.85, 0.023, filling)


func _torshi(origin: Vector3) -> void:
	# Tall glass jars at the back; glazed serving bowls in front of them.
	const BRINE := ["#748a26", "#dd9724", "#ad165f", "#476419", "#a29a19", "#d75314"]
	const VEG := ["#b8ca42", "#ffe044", "#ff50aa", "#84b639", "#ede353", "#ff9123"]
	for i in 6:
		var p := origin + Vector3((i % 2 - 0.5) * 0.445, 0, (i / 2 - 1) * 0.36)
		var base := Transform3D(Basis.IDENTITY, p)
		var jar := i < 2
		var h := (0.74 if i == 0 else 0.65) if jar else 0.145
		if jar:
			glass.add_lathe([Vector2(0.14, 0), Vector2(0.176, 0.04), Vector2(0.176, h - 0.04),
					Vector2(0.145, h), Vector2(0.145, h + 0.075)], 16, Color(0.76, 0.97, 1, 0.26), base)
			_disc(p + Vector3.UP * h * 0.5, 0.148, h - 0.03, BRINE[i], Basis.IDENTITY, 16)
			for j in 15:
				var a := j * 2.4
				var piece := p + Vector3(sin(a) * 0.133, 0.07 + j * (h - 0.14) / 14, cos(a) * 0.133)
				matte.add_sphere(0.038, 6, 4, Color(VEG[i]), Vector3(1, 1.6, 1), Transform3D(Basis.IDENTITY, piece))
			_line(p + Vector3(-0.12, 0.07, 0.127), p + Vector3(-0.12, h - 0.04, 0.127), 0.026, "#f7ffff")
			metal.add_torus(0.161, 0.013, 4, 16, TAU, Color("#d4eddf"),
					base * Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3.UP * (h - 0.03)))
		else:
			matte.add_lathe([Vector2(0.11, 0), Vector2(0.16, 0.045), Vector2(0.197, h),
					Vector2(0.17, h)], 16, Color("#fff3d7"), base)
			_disc(p + Vector3.UP * (h - 0.033), 0.172, 0.052, BRINE[i], Basis.IDENTITY, 16)
		metal.add_torus(0.146 if jar else 0.184, 0.017, 5, 16, TAU, Color("#daf8ff" if jar else TILE),
				base * Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3.UP * (h + 0.062 if jar else h)))
		for j in 11:
			var r := sqrt(j) * (0.031 if jar else 0.038)
			var pos := p + Vector3(sin(j * 2.4) * r, h + 0.044 - r * 0.28, cos(j * 2.4) * r)
			var tilt := Basis(Vector3.UP, 1.73 * j) * Basis(Vector3.RIGHT, 0.28 * sin(j))
			var color: String = BRINE[i] if j % 3 == 0 else VEG[i]
			if i in [2, 5]:
				_box(pos, Vector3(0.055, 0.052, 0.107), color, tilt)
			else:
				matte.add_sphere(0.04, 6, 4, Color(color), Vector3(1, 1, 1.12 if i == 3 else 1.87), Transform3D(tilt, pos))


func _service(counter: Vector3, pot: Vector3, extension: float) -> void:
	var center := counter + Vector3(-1.47, 0, 0)
	var deck := center + Vector3.RIGHT * extension * 0.5
	_box(deck + Vector3.UP * 0.43, Vector3(4.91 + extension, 0.93, 1.04), WOOD)
	for j in 10:
		_box(center + Vector3((j - 4.5) * 0.48, 0.43, 0.53), Vector3(0.432, 0.69, 0.05), "#994c26")
	if _restaurant:
		for j in 2:
			_box(center + Vector3(2.62 + j * 0.45, 0.43, 0.53), Vector3(0.41, 0.69, 0.05), "#994c26")
	_box(deck + Vector3.UP * 0.95, Vector3(4.98 + extension, 0.13, 1.11), "#c4864a")
	frame = Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * 1.21), counter + pot)
	_brass_pot(Vector3.ZERO)
	metal.add_torus(0.39, 0.04, 6, 20, TAU, Color("#ffcf6d"),
			frame * Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3.UP * 0.71))
	_disc(Vector3.UP * 0.70, 0.355, 0.03, "#63321b")
	_line(Vector3.UP * 0.67, Vector3(0.29, 1.40, -0.25), 0.053, BRASS)
	frame = Transform3D.IDENTITY
	for j in 2:
		_bowl(center + Vector3(-0.85 + j * 0.53, 1.02, 0.01), 0.25, CREAM, TEAL if j else RED)
	var case_center := center + Vector3(1.13, 1.02, 0)
	for i in 5:
		var p := case_center + Vector3((i - 2) * 0.50, 0.05, 0.11)
		_box(p, Vector3(0.47, 0.11, 0.63), "#d9cabe", Basis.IDENTITY, true)
		_box(p + Vector3.UP * 0.06, Vector3(0.39, 0.04, 0.55), [RED, "#57843a", "#f3c24a", "#a35323", TEAL][i])
		for j in 8:
			_disc(p + Vector3(sin(j * 2.4) * 0.129, 0.09, cos(j * 2.4) * 0.19), 0.059, 0.052,
					["#e53414", "#a4ba41", "#ff9b1f", "#fff3c5"][j % 4])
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


func _fence_lights(x: float) -> void:
	for i in 4:
		_box(Vector3(x, 1.18, 2.10 + i * 2.56), Vector3(0.11, 0.72, 0.11), WOOD)
	var prev := Vector3.ZERO
	for i in 19:
		var t := (i % 6) / 6.0
		var p := Vector3(x, 1.53 - 0.30 * sin(t * PI), 2.10 + i * 7.68 / 18)
		if i:
			_line(prev, p, 0.032)
		prev = p
		var bulb := p + Vector3(-signf(x) * 0.076, -0.097, 0)
		_line(p, bulb, 0.045)
		lights.add_sphere(0.077, 7, 4, Color("#fff7ae"), Vector3(1, 1.3, 1), Transform3D(Basis.IDENTITY, bulb))
		# Bring the additive core just in front of the bulb and the dark cable.
		var glow := bulb + Vector3(-0.02, 0.12, 0.10)
		_glow(glow, 1.03)
		_glow(glow, 0.42)


func _flowers(p: Vector3) -> void:
	_box(p + Vector3.UP * 0.14, Vector3(1.30, 0.28, 0.49), "#cbac87")
	_box(p + Vector3.UP * 0.28, Vector3(1.38, 0.081, 0.56), TILE)
	_box(p + Vector3.UP * 0.32, Vector3(1.24, 0.03, 0.43), WOOD)
	for i in 16:
		var stem := p + Vector3((i % 8 - 3.5) * 0.15, 0.36 + 0.04 * sin(i), (i / 8 - 0.5) * 0.18)
		for j in 4:
			var tilt := Basis(Vector3.UP, i + j * PI / 2) * Basis(Vector3.RIGHT, -0.64)
			matte.add_sphere(0.064, 5, 3, Color("#779632" if j % 2 else "#425c22"),
					Vector3(1, 0.57, 1.64), Transform3D(tilt, stem + tilt.z * 0.07))
		_disc(stem + Vector3.UP * 0.112, 0.057, 0.056, [RED, "#ffd052", TILE][i % 3], Basis.IDENTITY, 6)


func _dining(tables: Array) -> void:
	for table: Dictionary in tables:
		var center: Vector3 = table.center
		_disc(center + Vector3.UP * 0.36, 0.13, 0.72, WOOD, Basis.IDENTITY, 8)
		_disc(center + Vector3.UP * 0.66, 0.59, 0.145, WOOD, Basis.IDENTITY, 8)
		_disc(center + Vector3.UP * 0.74, 0.56, 0.064, "#aa683a", Basis.IDENTITY, 8)
		_disc(center + Vector3.UP * 0.777, 0.43, 0.018, OAK, Basis.IDENTITY, 8)
		for j in 4:
			var a := TAU * j / 4 + center.x
			var dish := center + Vector3(0.285 * sin(a), 0.79, 0.285 * cos(a))
			_bowl(dish, 0.145, CREAM, [RED, "#dda444", TEAL, "#e6c98a"][j])
			_disc(dish + Vector3.UP * 0.077, 0.055, 0.03, ["#f6bf61", "#c37531", "#97a54b", CREAM][j])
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
		if _restaurant:
			_box(Vector3(x, 0.14, 5.94), Vector3(0.18, 0.28, 7.86), WOOD)
			for i in 32:
				_box(Vector3(x, 0.55, 2.14 + i * 0.246), Vector3(0.12, 0.76, 0.12), OAK)
			_fence_lights(x)
		else:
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
	if _restaurant:
		var paving := Tiles._get_stone_tex("restaurant_road", Color("#574e47"), Color("#655b50"), Color("#453c36"))
		Tiles._add_floor_quad(root, "StoneRoad", Vector3(0, -0.215, 19.98), Vector2(44, 16), paving, Vector2(19, 8))
	else:
		_box(Vector3(0, -0.36, 19.98), Vector3(44, 0.29, 16), "#494242")
	for i in range(-17, 18):
		_box(Vector3(i * 0.68, -0.14, 11.99), Vector3(0.66, 0.22, 0.25), "#c5ab90")
		_box(Vector3(i * 2.62, -0.208, 15.55), Vector3(1.45, 0.012, 0.13), "#e3d3b7")
	# Sidewalk menu: two hinged boards, chalk dish icons and price strokes.
	var menu := Vector3(-6.25, 0, 5.26)
	for s: int in [-1, 1]:
		var tilt := Basis(Vector3.RIGHT, s * -0.31)
		var board := menu + Vector3(0, 0.48, s * 0.16)
		_box(board, Vector3(0.61, 1.02, 0.078), "#984a2a", tilt)
		if s > 0:
			_box(board + tilt * Vector3(0, 0, 0.046), Vector3(0.48, 0.82, 0.031), "#263d36", tilt)
			for j in 3:
				var row := board + tilt * Vector3(-0.116, 0.22 - 0.21 * j, 0.073)
				_disc(row, 0.056, 0.019, TILE, tilt * Basis(Vector3.RIGHT, PI / 2))
				_box(row + Vector3.RIGHT * 0.188, Vector3(0.18, 0.031, 0.018), TILE, tilt)
	var lamp := Vector3(-5.74, 0, 11.55)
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
	frame = Transform3D(Basis(Vector3.UP, 1.32).scaled(Vector3.ONE * 1.19), Vector3(2.56, 0, 11.12))
	_cat()
	frame = Transform3D(Basis(Vector3.UP, -1.29).scaled(Vector3.ONE * 0.76), Vector3(-4.48, -0.21, 13.67))
	_tuktuk()
	_box(Vector3(0, 2.11, -0.22), Vector3(1.59, 0.20, 2.50), "#ffb91b")
	_box(Vector3(0, 2.22, -0.22), Vector3(1.44, 0.072, 2.34), "#ffc535")
