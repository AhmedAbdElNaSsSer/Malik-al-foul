@tool
class_name LowPolyBuilder
extends RefCounted

## Builds flat-shaded, vertex-colored ArrayMeshes from low-poly primitives.
## Every triangle uses unshared vertices with exact outward face normals
## so every facet reads crisply on mobile GPUs without smoothing or outlines.

var _verts := PackedVector3Array()
var _norms := PackedVector3Array()
var _cols := PackedColorArray()


func clear() -> void:
	_verts.clear()
	_norms.clear()
	_cols.clear()


func get_triangle_count() -> int:
	return _verts.size() / 3


func add_tri(a: Vector3, b: Vector3, c: Vector3, col: Color, out_hint: Vector3 = Vector3.ZERO) -> void:
	var n: Vector3 = (c - a).cross(b - a)
	if n.length_squared() < 1e-10:
		return
	var vb: Vector3 = b
	var vc: Vector3 = c
	if out_hint != Vector3.ZERO and n.dot(out_hint) < 0.0:
		vb = c
		vc = b
		n = -n
	n = n.normalized()
	_verts.append(a)
	_verts.append(vb)
	_verts.append(vc)
	_norms.append(n)
	_norms.append(n)
	_norms.append(n)
	_cols.append(col)
	_cols.append(col)
	_cols.append(col)


func add_tri_double(a: Vector3, b: Vector3, c: Vector3, col: Color) -> void:
	var n: Vector3 = (c - a).cross(b - a)
	if n.length_squared() < 1e-10:
		return
	n = n.normalized()
	add_tri(a, b, c, col, n)
	add_tri(a, c, b, col, -n)


func add_quad(p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, col: Color, out_hint: Vector3) -> void:
	add_tri(p0, p1, p2, col, out_hint)
	add_tri(p0, p2, p3, col, out_hint)


func add_box_centered(size: Vector3, col: Color, xform: Transform3D = Transform3D.IDENTITY) -> void:
	var hx: float = size.x * 0.5
	var hy: float = size.y * 0.5
	var hz: float = size.z * 0.5
	var v000: Vector3 = xform * Vector3(-hx, -hy, -hz)
	var v100: Vector3 = xform * Vector3(hx, -hy, -hz)
	var v110: Vector3 = xform * Vector3(hx, hy, -hz)
	var v010: Vector3 = xform * Vector3(-hx, hy, -hz)
	var v001: Vector3 = xform * Vector3(-hx, -hy, hz)
	var v101: Vector3 = xform * Vector3(hx, -hy, hz)
	var v111: Vector3 = xform * Vector3(hx, hy, hz)
	var v011: Vector3 = xform * Vector3(-hx, hy, hz)

	var b: Basis = xform.basis
	add_quad(v011, v111, v101, v001, col, b * Vector3.BACK)     # +Z
	add_quad(v110, v010, v000, v100, col, b * Vector3.FORWARD)  # -Z
	add_quad(v111, v110, v100, v101, col, b * Vector3.RIGHT)    # +X
	add_quad(v010, v011, v001, v000, col, b * Vector3.LEFT)     # -X
	add_quad(v010, v110, v111, v011, col, b * Vector3.UP)       # +Y
	add_quad(v001, v101, v100, v000, col, b * Vector3.DOWN)     # -Y


func add_box_grounded(size: Vector3, col: Color, xform: Transform3D = Transform3D.IDENTITY) -> void:
	var shifted: Transform3D = xform * Transform3D(Basis.IDENTITY, Vector3(0.0, size.y * 0.5, 0.0))
	add_box_centered(size, col, shifted)


func add_cylinder_centered(r_top: float, r_bottom: float, height: float, segs: int, col: Color, xform: Transform3D = Transform3D.IDENTITY) -> void:
	var hy: float = height * 0.5
	var up_dir: Vector3 = xform.basis * Vector3.UP
	var dn_dir: Vector3 = xform.basis * Vector3.DOWN
	var top_center: Vector3 = xform * Vector3(0.0, hy, 0.0)
	var bot_center: Vector3 = xform * Vector3(0.0, -hy, 0.0)

	for i: int in range(segs):
		var a0: float = TAU * float(i) / float(segs)
		var a1: float = TAU * float(i + 1) / float(segs)
		var c0: float = cos(a0)
		var s0: float = sin(a0)
		var c1: float = cos(a1)
		var s1: float = sin(a1)

		var t0: Vector3 = xform * Vector3(c0 * r_top, hy, s0 * r_top)
		var t1: Vector3 = xform * Vector3(c1 * r_top, hy, s1 * r_top)
		var b0: Vector3 = xform * Vector3(c0 * r_bottom, -hy, s0 * r_bottom)
		var b1: Vector3 = xform * Vector3(c1 * r_bottom, -hy, s1 * r_bottom)

		var mid_a: float = (a0 + a1) * 0.5
		var slope_y: float = (r_bottom - r_top)
		var side_hint: Vector3 = xform.basis * Vector3(cos(mid_a) * height, slope_y, sin(mid_a) * height)

		if r_top > 1e-5 and r_bottom > 1e-5:
			add_quad(t0, t1, b1, b0, col, side_hint)
		elif r_bottom > 1e-5:
			add_tri(top_center, b1, b0, col, side_hint)
		elif r_top > 1e-5:
			add_tri(t0, t1, bot_center, col, side_hint)

		if r_top > 1e-5:
			add_tri(top_center, t0, t1, col, up_dir)
		if r_bottom > 1e-5:
			add_tri(bot_center, b1, b0, col, dn_dir)


func add_cylinder_grounded(r_top: float, r_bottom: float, height: float, segs: int, col: Color, xform: Transform3D = Transform3D.IDENTITY) -> void:
	var shifted: Transform3D = xform * Transform3D(Basis.IDENTITY, Vector3(0.0, height * 0.5, 0.0))
	add_cylinder_centered(r_top, r_bottom, height, segs, col, shifted)


func add_cone_centered(radius: float, height: float, segs: int, col: Color, xform: Transform3D = Transform3D.IDENTITY) -> void:
	add_cylinder_centered(0.0, radius, height, segs, col, xform)


func add_sphere(radius: float, segs: int, rings: int, col: Color, scale_vec: Vector3 = Vector3.ONE, xform: Transform3D = Transform3D.IDENTITY) -> void:
	var r_count: int = maxi(rings, 4)
	var s_count: int = maxi(segs, 5)
	var center: Vector3 = xform.origin
	for j: int in range(r_count):
		var phi0: float = PI * float(j) / float(r_count)
		var phi1: float = PI * float(j + 1) / float(r_count)
		var y0: float = cos(phi0) * radius * scale_vec.y
		var y1: float = cos(phi1) * radius * scale_vec.y
		var rad0: float = sin(phi0) * radius
		var rad1: float = sin(phi1) * radius

		for i: int in range(s_count):
			var th0: float = TAU * float(i) / float(s_count)
			var th1: float = TAU * float(i + 1) / float(s_count)
			var p00: Vector3 = xform * Vector3(cos(th0) * rad0 * scale_vec.x, y0, sin(th0) * rad0 * scale_vec.z)
			var p10: Vector3 = xform * Vector3(cos(th1) * rad0 * scale_vec.x, y0, sin(th1) * rad0 * scale_vec.z)
			var p01: Vector3 = xform * Vector3(cos(th0) * rad1 * scale_vec.x, y1, sin(th0) * rad1 * scale_vec.z)
			var p11: Vector3 = xform * Vector3(cos(th1) * rad1 * scale_vec.x, y1, sin(th1) * rad1 * scale_vec.z)

			if j == 0:
				var hint_top: Vector3 = ((p00 + p11 + p01) / 3.0) - center
				add_tri(p00, p11, p01, col, hint_top)
			elif j == r_count - 1:
				var hint_bot: Vector3 = ((p00 + p10 + p01) / 3.0) - center
				add_tri(p00, p10, p01, col, hint_bot)
			else:
				var hint_mid: Vector3 = ((p00 + p10 + p11 + p01) * 0.25) - center
				add_quad(p00, p10, p11, p01, col, hint_mid)


func add_lathe(profile: Array[Vector2], segs: int, col: Color, xform: Transform3D = Transform3D.IDENTITY) -> void:
	## Revolves a 2D (radius, y) profile around local +Y.
	## Profile should wind bottom-to-top on outer surfaces so (dy, -dr) points outward.
	var count: int = profile.size()
	if count < 2:
		return
	for k: int in range(count - 1):
		var r0: float = profile[k].x
		var y0: float = profile[k].y
		var r1: float = profile[k + 1].x
		var y1: float = profile[k + 1].y
		var dr: float = r1 - r0
		var dy: float = y1 - y0
		if absf(dr) < 1e-6 and absf(dy) < 1e-6:
			continue

		for i: int in range(segs):
			var a0: float = TAU * float(i) / float(segs)
			var a1: float = TAU * float(i + 1) / float(segs)
			var mid_a: float = (a0 + a1) * 0.5
			var out_local := Vector3(cos(mid_a) * dy, -dr, sin(mid_a) * dy)
			var out_world: Vector3 = xform.basis * out_local

			var p00: Vector3 = xform * Vector3(cos(a0) * r0, y0, sin(a0) * r0)
			var p10: Vector3 = xform * Vector3(cos(a1) * r0, y0, sin(a1) * r0)
			var p01: Vector3 = xform * Vector3(cos(a0) * r1, y1, sin(a0) * r1)
			var p11: Vector3 = xform * Vector3(cos(a1) * r1, y1, sin(a1) * r1)

			if r0 <= 1e-5:
				add_tri(p00, p01, p11, col, out_world)
			elif r1 <= 1e-5:
				add_tri(p00, p10, p01, col, out_world)
			else:
				add_quad(p00, p10, p11, p01, col, out_world)


func add_torus(major_r: float, minor_r: float, radial_segs: int, tubular_segs: int, arc_rad: float, col: Color, xform: Transform3D = Transform3D.IDENTITY) -> void:
	## Ring lies in the local XY plane (matching Three.js TorusGeometry).
	for i: int in range(tubular_segs):
		var u0: float = arc_rad * float(i) / float(tubular_segs)
		var u1: float = arc_rad * float(i + 1) / float(tubular_segs)
		var cu0: float = cos(u0)
		var su0: float = sin(u0)
		var cu1: float = cos(u1)
		var su1: float = sin(u1)
		var c0: Vector3 = xform * Vector3(cu0 * major_r, su0 * major_r, 0.0)
		var c1: Vector3 = xform * Vector3(cu1 * major_r, su1 * major_r, 0.0)
		var ring_mid: Vector3 = (c0 + c1) * 0.5

		for j: int in range(radial_segs):
			var v0: float = TAU * float(j) / float(radial_segs)
			var v1: float = TAU * float(j + 1) / float(radial_segs)
			var cv0: float = cos(v0)
			var sv0: float = sin(v0)
			var cv1: float = cos(v1)
			var sv1: float = sin(v1)

			var p00: Vector3 = xform * Vector3((major_r + minor_r * cv0) * cu0, (major_r + minor_r * cv0) * su0, minor_r * sv0)
			var p10: Vector3 = xform * Vector3((major_r + minor_r * cv0) * cu1, (major_r + minor_r * cv0) * su1, minor_r * sv0)
			var p11: Vector3 = xform * Vector3((major_r + minor_r * cv1) * cu1, (major_r + minor_r * cv1) * su1, minor_r * sv1)
			var p01: Vector3 = xform * Vector3((major_r + minor_r * cv1) * cu0, (major_r + minor_r * cv1) * su0, minor_r * sv1)

			var out_hint: Vector3 = ((p00 + p10 + p11 + p01) * 0.25) - ring_mid
			add_quad(p00, p10, p11, p01, col, out_hint)


func add_tube_quadratic(p0: Vector3, p1: Vector3, p2: Vector3, steps: int, radius: float, segs: int, col: Color) -> void:
	var pts: Array[Vector3] = []
	for s: int in range(steps + 1):
		var t: float = float(s) / float(steps)
		var omt: float = 1.0 - t
		pts.append(omt * omt * p0 + 2.0 * omt * t * p1 + t * t * p2)

	for s: int in range(steps):
		var a: Vector3 = pts[s]
		var b: Vector3 = pts[s + 1]
		var dir: Vector3 = (b - a).normalized()
		var up: Vector3 = Vector3.UP if absf(dir.dot(Vector3.UP)) < 0.95 else Vector3.RIGHT
		var right: Vector3 = dir.cross(up).normalized()
		var ortho_up: Vector3 = right.cross(dir).normalized()
		var seg_mid: Vector3 = (a + b) * 0.5

		for i: int in range(segs):
			var th0: float = TAU * float(i) / float(segs)
			var th1: float = TAU * float(i + 1) / float(segs)
			var off0: Vector3 = (right * cos(th0) + ortho_up * sin(th0)) * radius
			var off1: Vector3 = (right * cos(th1) + ortho_up * sin(th1)) * radius
			var q00: Vector3 = a + off0
			var q01: Vector3 = a + off1
			var q11: Vector3 = b + off1
			var q10: Vector3 = b + off0
			var hint: Vector3 = ((q00 + q01 + q11 + q10) * 0.25) - seg_mid
			add_quad(q00, q01, q11, q10, col, hint)


func commit() -> ArrayMesh:
	var mesh := ArrayMesh.new()
	if _verts.is_empty():
		return mesh
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _verts
	arrays[Mesh.ARRAY_NORMAL] = _norms
	arrays[Mesh.ARRAY_COLOR] = _cols
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh
