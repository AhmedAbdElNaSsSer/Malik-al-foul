extends RefCounted
## Hara stages. Local +Z faces out of each shop. All prop transforms are
## baked once into the world's surface batches, including the two street runs.

const IRON := "#302d2b"
const STEEL := "#686463"
const WOOD := "#633b24"
const OAK := "#97582c"
const BRASS := "#dc942c"
const CREAM := "#ffe7b9"
const FONT := preload("res://assets/fonts/Lalezar-Regular.ttf")

static var _weather: ShaderMaterial
var root: Node3D
var matte: LowPolyBuilder
var metal: LowPolyBuilder
var glass: LowPolyBuilder
var paint := LowPolyBuilder.new()
var lights := LowPolyBuilder.new()
var halos: Array[Transform3D] = []
var rng := RandomNumberGenerator.new()
var frame := Transform3D.IDENTITY


static func weathered_material() -> Material:
	if not _weather:
		var noise := FastNoiseLite.new()
		noise.frequency = 0.14
		noise.fractal_octaves = 4
		var image := noise.get_seamless_image(256, 256)
		image.generate_mipmaps()
		_weather = ShaderMaterial.new()
		_weather.shader = preload("res://scripts/world/hara_weather.gdshader")
		_weather.set_shader_parameter("grain", ImageTexture.create_from_image(image))
	return _weather


func build(parent: Node3D, m: LowPolyBuilder, mt: LowPolyBuilder, g: LowPolyBuilder,
		layout: Dictionary, halo: Texture2D) -> void:
	root = parent
	matte = m
	metal = mt
	glass = g
	rng.seed = 1707
	_pavement(layout)
	frame = Transform3D(Basis.IDENTITY, Vector3(-1.9, 0, -4.25))
	_facade(true)
	_bakery()
	frame = Transform3D(Basis(Vector3.UP, -PI / 2), Vector3(4.25, 0, 0.96))
	_facade(false)
	if not layout.shop_counter:
		_laundry()
	frame = Transform3D.IDENTITY
	_alley()
	_wires()
	frame = Transform3D(Basis.IDENTITY, layout.bakery_pos)
	_counter()
	frame = Transform3D(Basis(Vector3.UP, layout.cart_yaw), layout.cart_pos)
	if layout.shop_counter:
		_small_shop(layout.cart_pots)
	else:
		_cart(layout.cart_pots)
	frame = Transform3D(Basis.IDENTITY, layout.taameya_pos)
	_fryer()
	frame = Transform3D(Basis(Vector3.UP, -0.22), Vector3(-4.78, 0, 0.66))
	_cat()
	frame = Transform3D(Basis(Vector3.UP, -1.45), Vector3(-2.66, -0.21, 8.31))
	_tuktuk()
	_lighting(halo)
	# Flush details receive light, but needn't be submitted to either shadow cascade.
	_no_shadow_batch("Paint", paint, weathered_material())


func _no_shadow_batch(id: String, builder: LowPolyBuilder, material: Material) -> void:
	var instance := MeshInstance3D.new()
	instance.name = id
	instance.mesh = builder.commit()
	instance.material_override = material
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(instance)


func _box(at: Vector3, size: Vector3, paint: String, rot := Basis.IDENTITY, shiny := false) -> void:
	var batch := metal if shiny else matte
	batch.add_box_centered(size, Color(paint), frame * Transform3D(rot, at))


func _disc(at: Vector3, r: float, height: float, paint: String, rot := Basis.IDENTITY, sides := 12) -> void:
	metal.add_cylinder_centered(r, r, height, sides, Color(paint), frame * Transform3D(rot, at))


func _line(a: Vector3, b: Vector3, width: float, paint: String = IRON) -> void:
	var axis := (b - a).normalized()
	var up := Vector3.RIGHT if absf(axis.y) > 0.95 else Vector3.UP
	_box((a + b) / 2, Vector3(width, width, a.distance_to(b)), paint, Basis.looking_at(axis, up))


func _face(center: Vector3, w: float, h: float, color: Color, flat := false) -> void:
	var u := frame.basis.x * w * 0.5
	var v := (frame.basis.z if flat else frame.basis.y) * h * 0.5
	var c := frame * center
	paint.add_quad(c - u - v, c + u - v, c + u + v, c - u + v, color,
			frame.basis.y if flat else frame.basis.z)


func _sign(at: Vector3, w: float, h: float, text: String, ink: String, paper := "#eec58a", inset := 0.13) -> void:
	_box(at, Vector3(w, h, 0.14), WOOD)
	_box(at + Vector3(0, 0, 0.081), Vector3(w - 0.14, h - 0.14, 0.03), paper)
	var label := Label3D.new()
	label.text = text
	label.font = FONT
	label.font_size = 96
	label.outline_size = 0
	label.line_spacing = -12
	label.modulate = Color(ink)
	label.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var extent := FONT.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_CENTER, -1, 96)
	label.pixel_size = minf((w - 2 * inset) / extent.x, (h - 0.12) / extent.y * 1.16)
	label.transform = frame * Transform3D(Basis.IDENTITY, at + Vector3(0, 0.015, 0.115))
	root.add_child(label)


func _flower(p: Vector3) -> void:
	_line(p, p + Vector3(0, -0.32, 0), 0.04, "#476129")
	for side: int in [-1, 1]:
		_box(p + Vector3(side * 0.07, -0.22, 0), Vector3(0.18, 0.07, 0.03), "#54692d", Basis(Vector3.BACK, side * 0.5))
	for i in 6:
		var a := i * PI / 3
		_disc(p + Vector3(cos(a), sin(a), 0) * 0.095, 0.065, 0.025, "#bc3841", Basis(Vector3.RIGHT, PI / 2), 6)
	_disc(p + Vector3.BACK * 0.015, 0.07, 0.04, "#ffc343", Basis(Vector3.RIGHT, PI / 2), 8)


func _pavement(layout: Dictionary) -> void:
	_box(Vector3(0, -0.32, 0), Vector3(68, 0.2, 68), "#474446")
	# Two perpendicular kerbs, clipped diagonally across the near corner.
	_box(Vector3(4.2, -0.11, -5.4), Vector3(22.8, 0.2, 20.4), "#68625c")
	_box(Vector3(5.4, -0.11, 6), Vector3(20.4, 0.2, 2.4), "#68625c")
	matte.add_tri(Vector3(-7.2, -0.01, 4.8), Vector3(-4.8, -0.01, 4.8), Vector3(-4.8, -0.01, 7.2), Color("#68625c"), Vector3.UP)
	for i in range(-9, 14):
		for j in range(-14, 9):
			if j - i > 15:
				continue
			var center := Vector3(i + 0.5, 0, j + 0.5) * 0.8
			var tile := Color("#b4ada4").darkened(rng.randf_range(0, 0.16))
			# Fade to shadow in the alley and under the recessed storefronts.
			tile = tile.darkened(0.62 * smoothstep(4.2, 9.2, center.x - center.z))
			if j - i == 15:
				matte.add_tri(center + Vector3(-0.38, 0, -0.39), center + Vector3(0.39, 0, -0.39),
						center + Vector3(0.39, 0, 0.38), tile, Vector3.UP)
			else:
				_face(center, 0.78, 0.78, tile, true)
				_face(center + Vector3(0, 0.002, 0.374), 0.77, 0.022, tile.lightened(0.2), true)
	for side in 2:
		frame = Transform3D(Basis(Vector3.UP, -side * PI / 2), Vector3.ZERO)
		for i in range(-6 if side == 0 else -16, 16 if side == 0 else 6):
			_box(Vector3(i * 0.8 + 0.4, -0.108, 7.31), Vector3(0.795, 0.235, 0.24), "#e5ded4" if i % 2 == 0 else "#282729")
		for i in range(-2 if side == 0 else -6, 6 if side == 0 else 3):
			_face(Vector3(i * 4, -0.214, 12.0), 2.3, 0.135, Color("#bbb4a3"), true)
	frame = Transform3D(Basis(Vector3.UP, -PI / 4), Vector3.ZERO)
	for i in 5:
		_box(Vector3((i - 2) * 0.705, -0.108, 8.595), Vector3(0.7, 0.235, 0.24), "#282729" if i % 2 == 0 else "#e5ded4")
	frame = Transform3D.IDENTITY
	for i in 420:
		var p := Vector3(rng.randf_range(-15, 3), -0.215, rng.randf_range(-3, 15))
		_face(p, rng.randf_range(0.03, 0.18), rng.randf_range(0.02, 0.1), Color("#4a4542").lightened(rng.randf_range(-0.17, 0.35)), true)


func _facade(left: bool) -> void:
	var lo := -2.28 if left else -2.98
	var hi := 5.34 if left else 2.12
	var span := hi - lo
	var mid := (hi + lo) / 2
	var plaster := "#bd9f80" if left else "#ccb08c"
	# Recessed shop bay with a continuous apartment block above.
	_box(Vector3(mid, 1.79, -3.05), Vector3(span, 3.58, 3.4), "#413128")
	_box(Vector3(mid, 11.79, -2.38), Vector3(span, 16.42, 4.76), plaster)
	for bounds: Vector2 in [Vector2(lo, -1.68), Vector2(1.68, hi)]:
		_box(Vector3((bounds.x + bounds.y) / 2, 1.79, -0.67), Vector3(bounds.y - bounds.x, 3.58, 1.34), plaster)
	for floor_y: float in [3.66, 6.55, 9.44, 12.33]:
		_box(Vector3(mid, floor_y, 0.04), Vector3(span + 0.08, 0.16, 0.21), "#d5b797")
		_box(Vector3(mid, floor_y - 0.117, 0.035), Vector3(span, 0.08, 0.11), "#86674f")
	_bricks(lo, hi, true)
	for floor_idx in 3:
		var y := 5.08 + floor_idx * 2.89
		_window(-0.8 if left else -1.68, y, left or floor_idx == 2)
		_window(2.18 if left else 0.94, y, not left and floor_idx == 1)
		if left:
			_window(4.42, y, floor_idx == 0)
	_ac(Vector3(0.84 if left else -0.43, 4.65, 0.04))
	_ac(Vector3(3.42 if left else 1.65, 7.95, 0.04))
	_pipe(lo + 0.14 if left else hi - 0.13)
	# Visible return wall, perpendicular to the shopfront.
	var saved := frame
	frame = frame * Transform3D(Basis(Vector3.UP, -PI / 2 if left else PI / 2), Vector3(lo if left else hi, 0, 0))
	var side := -1.0 if left else 1.0
	_bricks(-4.7 if left else 0.0, 0.0 if left else 4.7, false)
	for i in 4:
		_window(1.64 * side, 2.04 + 2.95 * i, i == 2)
	_pipe(0.31 * side)
	_ac(Vector3(1.24 * side, 3.5, 0.1))
	frame = saved


func _bricks(lo: float, hi: float, opening: bool) -> void:
	# Staggered courses break through crumbling plaster at the corners and plinth.
	for row in 76:
		var y := 0.108 + row * 0.216
		var x := lo + (0.105 if row % 2 else 0.21)
		while x < hi:
			var w := minf(0.42 if x > lo + 0.12 else 0.21, hi - x + 0.21)
			var exposed := y > 6.6 or y < 0.54 or minf(x - lo, hi - x) < rng.randf_range(-0.45, 0.38)
			if not opening or absf(x) > 1.88 or y > 3.6:
				if exposed or rng.randf() < 0.07:
					var col := Color("#a55034" if exposed else "#af8e71").darkened(rng.randf_range(0.0, 0.31))
					_face(Vector3(x, y, 0.011), w - 0.02, 0.197, col)
					_face(Vector3(x, y - 0.092, 0.013), w - 0.02, 0.018, col.darkened(0.35))
			x += 0.42 if x > lo + 0.12 else 0.315
	for i in 35:
		var x := rng.randf_range(lo, hi)
		var y := rng.randf_range(0.2, 6.5)
		if opening and absf(x) < 1.8 and y < 3.7:
			continue
		for j in 4:
			var end := Vector3(x + rng.randf_range(-0.09, 0.09), y - rng.randf_range(0.05, 0.17), 0.019)
			var start := Vector3(x, y, 0.019)
			var dx := Vector3.RIGHT * 0.017
			paint.add_quad(frame * start, frame * end, frame * (end + dx), frame * (start + dx), Color("#80654e"), frame.basis.z)
			x = end.x
			y = end.y


func _window(x: float, y: float, balcony: bool) -> void:
	var p := Vector3(x, y, 0)
	_box(p, Vector3(1.19, 1.66, 0.13), "#584230")
	for side: int in [-1, 1]:
		_box(p + Vector3(0.275 * side, 0, 0.093), Vector3(0.53, 1.54, 0.08), "#284532")
		for i in 10:
			_face(p + Vector3(0.275 * side, 0.14 * i - 0.63, 0.138), 0.409, 0.105, Color("#466044"))
		_box(p + Vector3(0, side * 0.88, 0.09), Vector3(1.42, 0.14, 0.28), "#dab995")
	if not balcony:
		return
	_box(p + Vector3(0, -1.11, 0.42), Vector3(2.28, 0.22, 0.92), "#bf9f80")
	for k in 2:
		var level := -0.87 + k * 0.66
		_box(p + Vector3(0, level, 0.82), Vector3(2.2, 0.065, 0.07), IRON)
		for s: int in [-1, 1]:
			_box(p + Vector3(s * 1.07, level, 0.41), Vector3(0.07, 0.065, 0.82), IRON)
			_box(p + Vector3(s * 1.07, -0.59, 0.24 + k * 0.29), Vector3(0.044, 0.81, 0.044), IRON)
	for j in 13:
		_box(p + Vector3((j - 6) * 0.178, -0.59, 0.82), Vector3(0.043, 0.82, 0.043), IRON)


func _ac(p: Vector3) -> void:
	_box(p + Vector3.BACK * 0.22, Vector3(0.9, 0.65, 0.47), "#d4c4a8")
	_disc(p + Vector3(-0.13, 0, 0.46), 0.26, 0.04, "#504941", Basis(Vector3.RIGHT, PI / 2))
	for i in range(-3, 4):
		_box(p + Vector3(-0.13, i * 0.067, 0.487), Vector3(0.51, 0.023, 0.02), "#a69986")
		_box(p + Vector3(0.29, i * 0.067, 0.46), Vector3(0.17, 0.03, 0.02), "#736457")
	metal.add_tube_quadratic(frame * (p + Vector3(0, 0, 0.2)), frame * (p + Vector3(0.1, -1.1, 0.25)), frame * (p + Vector3(0.59, -0.47, 0)), 6, 0.032, 5, Color(IRON))


func _pipe(x: float) -> void:
	_disc(Vector3(x, 4.5, 0.09), 0.061, 9.0, "#63564c", Basis.IDENTITY, 6)
	for i in 6:
		_box(Vector3(x, 0.5 + i * 1.5, 0.09), Vector3(0.21, 0.077, 0.18), IRON)


func _bakery() -> void:
	_sign(Vector3(0, 3.18, 0.18), 3.87, 0.99, "فرن الحاج سيد", "#231912")
	for i in 5:
		_box(Vector3(0, 2.12 + 0.134 * i, 0.04), Vector3(3.34, 0.109, 0.18), "#265787")
	for s: int in [-1, 1]:
		_box(Vector3(s * 1.63, 1.13, 0.02), Vector3(0.095, 2.26, 0.12), "#244061")
	_box(Vector3(-0.36, 0.31, -0.64), Vector3(2.04, 0.61, 1.29), "#7d4329")
	var hearth := Vector3(-0.37, 0.66, -0.14)
	_box(hearth + Vector3(0, 0.27, -0.54), Vector3(1.44, 0.82, 0.9), "#33190d")
	for layer in 2:
		for i in 13:
			var a := (i + 0.5) * PI / 13
			var p := hearth + Vector3(cos(a), sin(a), 0) * (0.61 + layer * 0.233)
			_box(p, Vector3(0.222, 0.14 + 0.055 * layer, 0.61), "#a3431e" if i % 2 else "#883c20", Basis(Vector3.BACK, a))
	for i in 9:
		var p := hearth + Vector3((i - 4) * 0.093, 0.105, 0.055)
		lights.add_cylinder_centered(0, 0.093, rng.randf_range(0.18, 0.61), 5, Color("#fff169" if i % 2 else "#ff5813"), frame * Transform3D(Basis(Vector3.BACK, sin(i) * 0.34), p))
	_glow(hearth + Vector3(0, 0.17, 0.27), 1.96)
	_lamp(hearth + Vector3(0, 0.26, 0.32), 1.45, 0.85)
	for side: int in [-1, 1]:
		for i in (2 if side < 0 else 4):
			var p := Vector3(-1.27 if side < 0 else 1.17, 0.146 + i * 0.29, 0.31 if side < 0 else -0.14)
			matte.add_sphere(0.5, 8, 5, Color("#ead2ab" if i % 2 else "#cab191"), Vector3(0.94, 0.36, 0.82), frame * Transform3D(Basis(Vector3.UP, sin(i) * 0.2), p))
			_face(p + Vector3(0, 0, 0.39), 0.52, 0.022, Color("#94724f"))
	_sign(Vector3(2.94, 2.15, 0.14), 2.12, 1.96, "الطعمية\nمية مية", "#204c63", "#e4c698")
	_box(Vector3(4.59, 1.32, 0.04), Vector3(1.17, 2.64, 0.1), "#34261f")
	for i in 5:
		_face(Vector3(4.59, i * 0.5 + 0.27, 0.1), 0.99, 0.42, Color("#593a27"))


func _laundry() -> void:
	for i in 21:
		_box(Vector3(0, 0.068 + i * 0.13, -0.025), Vector3(3.36, 0.108, 0.16), "#3f5c41" if i % 3 else "#445f45")
	_sign(Vector3(0, 2.86, 0.48), 3.79, 1.03, "مكوجي الأمانة", "#133c28")
	for i in 16:
		_box(Vector3((i - 7.5) * 0.25, 3.88, 0.38), Vector3(0.248, 0.078, 0.83),
				"#875b47" if i % 2 else "#b99476", Basis(Vector3.RIGHT, 0.25))
	_box(Vector3(-2.19, 1.27, 0.05), Vector3(0.83, 2.54, 0.14), WOOD)
	_face(Vector3(-2.19, 1.41, 0.13), 0.66, 1.87, Color("#31241a"))
	_box(Vector3(-2.19, 0.64, 0.21), Vector3(1.03, 0.22, 0.56), "#caa885")


func _alley() -> void:
	_box(Vector3(6.88, 9, -6.9), Vector3(5.68, 18, 3.16), "#74614e")
	frame = Transform3D(Basis.IDENTITY, Vector3(0, 0, -5.32))
	for i in 5:
		_window(5.28, 2 + i * 2.92, i % 2 == 1)
		_window(7.64, 2 + i * 2.92, i % 2 == 0)
		_box(Vector3(6.88, 3.41 + i * 2.92, 0), Vector3(5.68, 0.17, 0.32), "#886a50")
	_pipe(4.49)
	_ac(Vector3(6.58, 5.46, 0.01))
	frame = Transform3D.IDENTITY
	# A dish on the alley balcony and a concrete utility pole with lamp arm.
	var dish := Vector3(2.73, 5.41, -3.09)
	_line(dish - Vector3.UP * 0.84, dish, 0.07)
	_disc(dish, 0.49, 0.1, "#d4c9b9", Basis(Vector3.RIGHT, 1.12), 18)
	_line(dish, dish + Vector3(0, -0.18, 0.43), 0.047)
	_box(dish + Vector3(0, -0.18, 0.43), Vector3.ONE * 0.104, IRON)
	var foot := Vector3(3.66, 0, 3.72)
	_box(foot + Vector3.UP * 0.55, Vector3(0.42, 1.1, 0.42), "#726a64")
	_box(foot + Vector3.UP * 0.1, Vector3(0.59, 0.2, 0.59), "#afa596")
	_box(foot + Vector3.UP * 3.47, Vector3(0.245, 6.94, 0.245), "#aaa49e")
	for h: float in [1.1, 3.2, 6.39]:
		_box(foot + Vector3.UP * h, Vector3(0.32, 0.104, 0.32), STEEL)
	var hook := foot + Vector3.UP * 6.34
	_line(hook, hook + Vector3(-1.14, 0.52, 0), 0.075)
	_box(hook + Vector3(-1.24, 0.5, 0), Vector3(0.58, 0.16, 0.29), STEEL)
	_box(hook + Vector3(-1.24, 0.39, 0), Vector3(0.47, 0.065, 0.24), CREAM)
	for i in 2:
		var start := hook - Vector3.UP * i * 0.18
		for end: Vector3 in [Vector3(1.72, 5.32, -4.17), Vector3(9, 6.12, 7.9)]:
			metal.add_tube_quadratic(start, (start + end) / 2 - Vector3.UP * 1.45, end, 12, 0.019, 4, Color(IRON))


func _wires() -> void:
	var join := Vector3(-0.23, 7.12, 0.29)
	var colors := ["#ffbb18", "#d73c28", "#398657", "#f36432", "#2769b9"]
	for end: Vector3 in [Vector3(-1.77, 6.96, -4.08), Vector3(4.21, 6.99, 1.35), Vector3(4.22, 7.81, -1.98)]:
		var control := (join + end) / 2 - Vector3.UP * 1.31
		metal.add_tube_quadratic(join, control, end, 14, 0.027, 5, Color("#6e4926"))
		for i in 9:
			var a := join.bezier_interpolate(join.lerp(control, 2.0 / 3), end.lerp(control, 2.0 / 3), end, (i + 0.09) / 9)
			var b := join.bezier_interpolate(join.lerp(control, 2.0 / 3), end.lerp(control, 2.0 / 3), end, (i + 0.94) / 9)
			var tip := (a + b) / 2 - Vector3.UP * rng.randf_range(0.54, 0.77)
			matte.add_tri_double(a, b, tip, Color(colors[(i + halos.size()) % colors.size()]))
			if i % 2 == 0:
				var bulb := a + Vector3(-0.065, -0.3, 0.065)
				_line(a, bulb, 0.029)
				lights.add_sphere(0.083, 6, 4, Color("#fff2bc"), Vector3(1, 1.23, 1), Transform3D(Basis.IDENTITY, bulb))
				_glow(bulb, 0.82)
	var p := join - Vector3.UP * 1.28
	_line(join, p, 0.04, BRASS)
	lights.add_cylinder_centered(0.32, 0.32, 0.75, 8, Color("#fff6b1"), Transform3D(Basis.IDENTITY, p))
	for i in 8:
		var offset := Vector3(cos(i * PI / 4), 0, sin(i * PI / 4)) * 0.324
		_line(p + offset - Vector3.UP * 0.4, p + offset + Vector3.UP * 0.4, 0.058, "#955510")
	for sign_y: int in [-1, 1]:
		_disc(p + Vector3.UP * sign_y * 0.39, 0.433, 0.104, BRASS, Basis.IDENTITY, 8)
		metal.add_cylinder_centered(0.069, 0.38, 0.37, 8, Color(BRASS),
				Transform3D(Basis(Vector3.RIGHT, PI if sign_y < 0 else 0.0), p + Vector3.UP * sign_y * 0.61))
		_disc(p + Vector3.UP * sign_y * 0.83, 0.094, 0.16, BRASS)
	_glow(p + Vector3(-0.28, 0.11, 0.28), 2.34)
	_lamp(p, 1.72, 1.1)


func _glow(p: Vector3, size: float) -> void:
	halos.append(Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * size), frame * p))


func _lamp(p: Vector3, reach: float, energy: float) -> void:
	var lamp := OmniLight3D.new()
	lamp.light_color = Color("#ff972f")
	lamp.omni_range = reach
	lamp.light_energy = energy
	lamp.position = frame * p
	root.add_child(lamp)


func _lighting(halo: Texture2D) -> void:
	var lit := StandardMaterial3D.new()
	lit.vertex_color_use_as_albedo = true
	lit.vertex_color_is_srgb = true
	lit.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_no_shadow_batch("Filaments", lights, lit)
	var glow := StandardMaterial3D.new()
	glow.albedo_texture = halo
	glow.albedo_color = Color(1, 0.65, 0.23, 0.76)
	glow.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	glow.billboard_keep_scale = true
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	glow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glow.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	var batch := MultiMeshInstance3D.new()
	batch.multimesh = MultiMesh.new()
	batch.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	batch.multimesh.mesh = QuadMesh.new()
	batch.multimesh.instance_count = halos.size()
	for i in halos.size():
		batch.multimesh.set_instance_transform(i, halos[i])
	batch.material_override = glow
	batch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(batch)


func _counter() -> void:
	_box(Vector3(0, 0.53, 0), Vector3(3.22, 0.84, 0.95), WOOD)
	for i in 16:
		_face(Vector3((i - 7.5) * 0.197, 0.55, 0.48), 0.182, 0.65, Color(OAK).darkened(rng.randf_range(0.0, 0.26)))
	for s: int in [-1, 1]:
		for t: int in [-1, 1]:
			_box(Vector3(1.54 * s, 0.5, t * 0.46), Vector3(0.12, 1, 0.12), OAK)
	_box(Vector3(0, 0.955, 0), Vector3(3.36, 0.15, 1.14), "#bb7f45")
	_box(Vector3(0, 0.14, 0.49), Vector3(3.26, 0.12, 0.08), "#75411c")
	for i in 5:
		var p := Vector3((i - 2) * 0.64, 1.03, 0.205)
		var h := 0.123 if i == 1 or i == 4 else 0.054
		_disc(p + Vector3.UP * h * 0.5, 0.299, h, "#b46b2b")
		p.y += h
		matte.add_sphere(0.319, 12, 5, Color("#f6c577"), Vector3(1, 0.26, 1), frame * Transform3D(Basis.IDENTITY, p))
		for j in 13:
			var a := j * 2.4
			var r := 0.02 * j
			_face(p + Vector3(cos(a) * r, 0.085 - r * r * 0.5, sin(a) * r), 0.054, 0.048, Color("#ab5c23"), true)


func _small_shop(pots: Array[Vector3]) -> void:
	# Cart-local +Z faces the queue. The open bay starts at Z = -1.8.
	_box(Vector3(0, 1.41, -2.24), Vector3(3.36, 2.82, 0.08), "#70422d")
	for side: int in [-1, 1]:
		_box(Vector3(1.69 * side, 1.58, -1.75), Vector3(0.15, 3.16, 0.26), WOOD)
	_box(Vector3(0, 1.26, -1.91), Vector3(3.34, 0.11, 0.56), OAK)
	for i in 7:
		var jar := Vector3((i - 3) * 0.45, 1.49, -1.88)
		_disc(jar, 0.132, 0.36, [CREAM, "#ad3924", "#c78928"][i % 3])
		_disc(jar + Vector3.UP * 0.20, 0.14, 0.06, IRON)

	_sign(Vector3(0, 3.91, -1.15), 4.65, 0.89, "محل عم حسن للفول والطعمية", "#311708", "#ffe1aa", 0.46)
	for side: int in [-1, 1]:
		_flower(Vector3(side * 2.06, 4.00, -1.02))
	for i in 15:
		var x := (i - 7) * 0.30
		var stripe := "#af2118" if i % 2 == 0 else "#f2e5d4"
		_box(Vector3(x, 3.33, -0.55), Vector3(0.30, 0.07, 1.72), stripe, Basis(Vector3.RIGHT, 0.23))
		_box(Vector3(x, 3.02, 0.29), Vector3(0.30, 0.25, 0.08), stripe)
		_disc(Vector3(x, 2.90, 0.29), 0.15, 0.08, stripe, Basis(Vector3.RIGHT, PI / 2), 10)

	# Tiled masonry base, stone worktop and two returns framing the server.
	_box(Vector3(-0.30, 0.10, -0.55), Vector3(4.10, 0.20, 2.46), "#504237")
	_box(Vector3(-0.30, 0.56, 0.24), Vector3(4.08, 0.74, 0.86), "#ad8963")
	for i in 8:
		_face(Vector3((i - 3.5) * 0.51 - 0.30, 0.55, 0.676), 0.502, 0.67, Color("#e8c294"))
	_box(Vector3(-0.30, 0.96, 0.33), Vector3(4.20, 0.16, 1.16), "#aaa7a1", Basis.IDENTITY, true)
	for side: int in [-1, 1]:
		var x := 1.58 * side - 0.30
		_box(Vector3(x, 0.55, -0.98), Vector3(0.92, 0.72, 1.59), "#dbb889")
		_box(Vector3(x, 0.96, -1.02), Vector3(1.04, 0.16, 1.54), "#aaa7a1", Basis.IDENTITY, true)
	for i in pots.size():
		var p := pots[i]
		_disc(p + Vector3.UP * 0.13, 0.36, 0.26, "#b17722", Basis.IDENTITY, 18)
		_disc(p + Vector3.UP * 0.06, 0.37, 0.035, "#e4a63f", Basis.IDENTITY, 18)
		_disc(p + Vector3.UP * 0.26, 0.396, 0.065, "#ffc259", Basis.IDENTITY, 18)
		_disc(p + Vector3.UP * 0.295, 0.331, 0.018, ["#975621", "#aa3e12", "#df8e23"][i], Basis.IDENTITY, 18)
		for j in 12:
			var angle := j * 2.4
			var bean := Vector3(cos(angle), 0, sin(angle)) * (0.022 * j)
			_disc(p + bean + Vector3.UP * 0.305, 0.04, 0.025, "#eeaf52", Basis.IDENTITY, 6)
	# Stacks of enamel plates and a basket of baladi bread.
	for stack: Vector3 in [Vector3(-1.94, 1.04, -0.55), Vector3(1.34, 1.04, -1.38)]:
		for i in 3:
			_disc(stack + Vector3.UP * (0.032 + i * 0.065), 0.32, 0.053, "#f8ecd6", Basis.IDENTITY, 16)
		_disc(stack + Vector3.UP * 0.191, 0.25, 0.015, "#c7b59c")
	for basket: Vector3 in [Vector3(-1.95, 1.11, -1.35), Vector3(-1.85, 1.11, 0.42)]:
		_disc(basket, 0.43, 0.14, OAK)
		_disc(basket + Vector3.UP * 0.07, 0.46, 0.05, "#c4894a")
		for i in 6:
			var loaf := basket + Vector3(cos(i * 2.4) * 0.22, 0.16 + i * 0.027, sin(i * 2.4) * 0.22)
			matte.add_sphere(0.17, 8, 5, Color("#edae5e"), Vector3(1, 0.88, 1), frame.translated_local(loaf))
	_lamp(Vector3(0, 2.36, 0.03), 3.0, 0.73)


func _cart(pots: Array[Vector3]) -> void:
	_box(Vector3(0, 0.84, 0), Vector3(2.96, 0.91, 1.27), OAK)
	for x: float in [-1.45, 1.45]:
		for z: float in [-0.6, 0.6]:
			_box(Vector3(x, 1.94, z), Vector3(0.095, 3.22, 0.095), WOOD)
			_disc(Vector3(x, 1.47, z), 0.074, 0.16, BRASS)
		for j in 6:
			_box(Vector3(x, 0.84, (j - 2.5) * 0.181), Vector3(0.092, 0.8, 0.161), "#b17037")
	_box(Vector3(0, 1.31, 0), Vector3(3.16, 0.14, 1.51), "#85725d", Basis.IDENTITY, true)
	if pots.size() == 1:
		for x: float in [-1.35, -0.09]:
			_box(Vector3(x, 1.48, -0.25), Vector3(0.05, 0.2, 0.66), OAK)
		for i in 5:
			var p := Vector3(-1.2 + i * 0.237, 1.5, -0.32)
			matte.add_sphere(0.146, 7, 4, Color("#c68944"), Vector3(0.7, 1.48, 1.08), frame.translated_local(p))
		_box(Vector3(-0.72, 1.49, 0.014), Vector3(1.28, 0.18, 0.044), OAK)
	_box(Vector3(0, 0.41, 0), Vector3(3.04, 0.14, 1.36), WOOD)
	_sign(Vector3(0, 0.86, 0.68), 2.88, 1.06, "عم حسن\nفول وطعمية", "#25140d")
	for s: int in [-1, 1]:
		_flower(Vector3(s * 1.13, 0.97, 0.813))
		var hub := Vector3(s * 1.04, 0.355, 0.86)
		metal.add_torus(0.315, 0.054, 5, 14, TAU, Color(IRON), frame * Transform3D(Basis.IDENTITY, hub))
		for i in 4:
			_box(hub, Vector3(0.61, 0.05, 0.045), OAK, Basis(Vector3.BACK, i * PI / 4))
		_disc(hub, 0.109, 0.14, BRASS, Basis(Vector3.RIGHT, PI / 2))
	for pot in pots:
		_brass_pot(pot)
	_awning()


func _brass_pot(pot: Vector3) -> void:
	# The cooking station supplies the lid and steam.
	# Alternate facets suggest polished brass even in the awning's shade.
	var profile := [Vector2(0.37, 0), Vector2(0.54, 0.13), Vector2(0.58, 0.38),
			Vector2(0.48, 0.57), Vector2(0.39, 0.67)]
	for i in 24:
		var a := i * TAU / 24
		var b := (i + 1) * TAU / 24
		var u := Vector3(cos(a), 0, sin(a))
		var v := Vector3(cos(b), 0, sin(b))
		var tint := Color("#994d0a").lerp(Color("#ffd56d"), pow(absf(cos(a - 2.29)), 12))
		for j in 4:
			var low: Vector2 = profile[j]
			var high: Vector2 = profile[j + 1]
			var bottom := pot + Vector3.UP * low.y
			var top := pot + Vector3.UP * high.y
			metal.add_quad(frame * (bottom + u * low.x), frame * (bottom + v * low.x),
					frame * (top + v * high.x), frame * (top + u * high.x), tint, frame.basis * u)
	_disc(pot + Vector3.UP * 0.666, 0.46, 0.054, "#ffc153", Basis.IDENTITY, 16)
	for h: float in [0.115, 0.58]:
		_disc(pot + Vector3.UP * h, 0.55 if h < 0.2 else 0.495, 0.036, "#f6ba4e", Basis.IDENTITY, 16)
	lights.add_torus(0.449, 0.019, 4, 20, TAU, Color("#ffc457"), frame * Transform3D(Basis(Vector3.RIGHT, PI / 2), pot + Vector3.UP * 0.692))
	for s: int in [-1, 1]:
		metal.add_torus(0.127, 0.032, 5, 9, TAU, Color(BRASS), frame * Transform3D(Basis.IDENTITY, pot + Vector3(s * 0.62, 0.43, 0)))


func _awning() -> void:
	for i in 11:
		var x := (i - 5) * 0.315
		var col := "#c42b20" if i % 2 == 0 else "#fff2dd"
		_box(Vector3(x, 3.55, -0.45), Vector3(0.315, 0.081, 0.99), col, Basis(Vector3.RIGHT, -0.42))
		_box(Vector3(x, 3.55, 0.45), Vector3(0.315, 0.081, 0.99), col, Basis(Vector3.RIGHT, 0.42))
		_box(Vector3(x, 3.23, 0.893), Vector3(0.315, 0.27, 0.072), col)
		_disc(Vector3(x, 3.1, 0.893), 0.157, 0.066, col, Basis(Vector3.RIGHT, PI / 2), 10)


func _fryer() -> void:
	# Slightly smaller pan. The cook stays full size and shifts in with the rim.
	var station := frame
	var pan_scale := 0.86
	frame = Transform3D(station.basis.scaled(Vector3(pan_scale, pan_scale, pan_scale)), station.origin)
	_box(Vector3(0, 0.48, 0), Vector3(1.93, 0.85, 2.03), "#45403a")
	for i in 3:
		_box(Vector3(-0.976, 0.53, (i - 1) * 0.65), Vector3(0.055, 0.64, 0.59), STEEL, Basis.IDENTITY, true)
		_box(Vector3(-1.017, 0.68, (i - 1) * 0.65), Vector3(0.055, 0.043, 0.22), IRON)
	_box(Vector3(0, 0.91, 0), Vector3(2.09, 0.129, 2.12), "#81786e", Basis.IDENTITY, true)
	_disc(Vector3(0, 1.04, 0), 0.94, 0.19, "#242222", Basis.IDENTITY, 24)
	_disc(Vector3(0, 1.135, 0), 0.83, 0.018, "#ae7216", Basis.IDENTITY, 24)
	for i in 9:
		var a := i * TAU / 9
		var p := Vector3(cos(a) * 0.575, 1.153, sin(a) * 0.575)
		_disc(p, 0.165, 0.062, "#d58b21", Basis.IDENTITY, 9)
		_disc(p + Vector3.UP * 0.034, 0.122, 0.036, "#edb943", Basis.IDENTITY, 8)
		for j in 4:
			_face(p + Vector3(cos(j) * 0.189, 0.005, sin(j) * 0.189), 0.046, 0.036, Color("#ffdc80"), true)
	for s: int in [-1, 1]:
		_box(Vector3(0, 1.16, s * 0.956), Vector3(0.54, 0.064, 0.14), IRON)
	# Aproned cook behind the pan, at the smaller rim.
	frame = station * Transform3D(Basis(Vector3.UP, -1.35), Vector3(1.29, 0, 0.12) * pan_scale)
	var skin := "#cf8a55"
	_box(Vector3(0, 0.51, 0), Vector3(0.49, 0.98, 0.33), IRON)
	_box(Vector3(0, 1.21, 0), Vector3(0.57, 0.69, 0.373), "#fff1d9")
	_box(Vector3(0, 1.09, 0.205), Vector3(0.49, 0.66, 0.054), "#353538")
	_box(Vector3(0, 1.745, 0), Vector3(0.475, 0.464, 0.445), skin)
	_box(Vector3(0, 1.985, -0.02), Vector3(0.52, 0.166, 0.49), "#26201e")
	_box(Vector3(0, 1.65, 0.23), Vector3(0.26, 0.056, 0.039), IRON)
	for s: int in [-1, 1]:
		_box(Vector3(s * 0.103, 1.79, 0.228), Vector3(0.048, 0.069, 0.02), IRON)
		_line(Vector3(s * 0.18, 1.54, 0.199), Vector3(s * 0.154, 1.33, 0.222), 0.054)
		_line(Vector3(s * 0.31, 1.48, 0), Vector3(s * 0.42, 1.25, 0.24), 0.204, "#ffe9d2")
		_line(Vector3(s * 0.42, 1.25, 0.24), Vector3(s * 0.36, 1.26, 0.61), 0.142, skin)
	_line(Vector3(-0.36, 1.29, 0.6), Vector3(-0.16, 1.17, 1.11), 0.039, STEEL)


func _cat() -> void:
	var fur := Color("#e58023")
	matte.add_sphere(0.219, 8, 5, fur, Vector3(1.1, 1.4, 1), frame.translated_local(Vector3(0, 0.28, 0)))
	matte.add_sphere(0.216, 9, 5, fur, Vector3.ONE, frame.translated_local(Vector3(0, 0.61, 0.095)))
	for s: int in [-1, 1]:
		matte.add_cone_centered(0.093, 0.22, 4, fur.darkened(0.17), frame.translated_local(Vector3(s * 0.132, 0.788, 0.089)))
		_box(Vector3(s * 0.079, 0.625, 0.291), Vector3(0.045, 0.056, 0.033), IRON)
		_disc(Vector3(s * 0.093, 0.141, 0.154), 0.066, 0.28, CREAM, Basis.IDENTITY, 7)
	_box(Vector3(0, 0.542, 0.298), Vector3(0.135, 0.072, 0.067), CREAM)
	matte.add_tube_quadratic(frame * Vector3(0, 0.113, -0.05), frame * Vector3(-0.61, -0.054, -0.15), frame * Vector3(-0.5, 0.46, 0), 7, 0.052, 6, fur)


func _tuktuk() -> void:
	var yellow := "#ffb312"
	var black := "#242427"
	var axle := Basis(Vector3.BACK, PI / 2)
	_box(Vector3(0, 0.46, -0.18), Vector3(1.39, 0.24, 2.34), black)
	_box(Vector3(0, 0.83, -0.96), Vector3(1.44, 0.73, 0.91), black)
	_box(Vector3(0, 1.1, -0.96), Vector3(1.46, 0.084, 0.94), yellow)
	_box(Vector3(0, 1.52, -1.29), Vector3(1.39, 0.84, 0.14), black)
	_box(Vector3(0, 1.99, -0.22), Vector3(1.55, 0.202, 2.44), black)
	_box(Vector3(0, 2.105, -0.22), Vector3(1.37, 0.072, 2.25), "#393534")
	_box(Vector3(0, 0.91, 0.87), Vector3(1.37, 0.61, 0.64), black)
	_box(Vector3(0, 0.71, -0.62), Vector3(1.27, 0.21, 0.57), "#554037")
	_box(Vector3(0, 0.995, -0.84), Vector3(1.27, 0.61, 0.14), "#57463d")
	_box(Vector3(0, 0.71, 0.22), Vector3(0.73, 0.144, 0.4), "#48372d")
	for i in 3:
		_box(Vector3(0, 0.84 + 0.084 * i, 1.2), Vector3(0.34, 0.038, 0.042), STEEL, Basis.IDENTITY, true)
	_box(Vector3(0, 1.18, 0.91), Vector3(1.419, 0.245, 0.66), yellow)
	_box(Vector3(0, 1.976, 0.947), Vector3(1.5, 0.188, 0.195), yellow)
	var tilt := Basis(Vector3.RIGHT, -0.31)
	_box(Vector3(0, 1.588, 1.092), Vector3(1.362, 0.76, 0.08), "#344049", tilt)
	for x: float in [0.242, 0.356]:
		_line(Vector3(x - 0.25, 1.32, 1.23), Vector3(x, 1.9, 1.043), 0.049, "#586472")
	glass.add_box_centered(Vector3(1.28, 0.67, 0.027), Color(0.29, 0.39, 0.48, 0.33), frame * Transform3D(tilt, Vector3(0, 1.594, 1.151)))
	for s: int in [-1, 1]:
		_box(Vector3(s * 0.681, 1.588, 1.092), Vector3(0.088, 0.804, 0.12), yellow, tilt)
		for z: float in [0.55, -0.47]:
			_box(Vector3(s * 0.673, 1.23, z), Vector3(0.088, 1.42, 0.096), IRON)
		_box(Vector3(s * 0.478, 0.919, 1.206), Vector3(0.236, 0.166, 0.067), CREAM)
		_box(Vector3(s * 0.72, 0.79, -1.245), Vector3(0.065, 0.188, 0.135), "#aa3827")
		_box(Vector3(s * 0.72, 0.403, 0.035), Vector3(0.142, 0.068, 1.08), "#655e56")
		_box(Vector3(s * 0.813, 1.428, 0.926), Vector3(0.15, 0.203, 0.111), IRON)
	_line(Vector3(-0.44, 1.27, 1.277), Vector3(0.24, 1.53, 1.203), 0.041)
	_box(Vector3(0, 0.71, 1.328), Vector3(0.39, 0.133, 0.66), "#484141")
	for pos: Vector3 in [Vector3(0, 0.32, 1.356), Vector3(0.67, 0.32, -0.94), Vector3(-0.67, 0.32, -0.94)]:
		_disc(pos, 0.329, 0.224, "#17171a", axle, 14)
		_disc(pos, 0.164, 0.235, "#736d62", axle)
		_disc(pos, 0.094, 0.25, IRON, axle)
