@tool
class_name PaletteSwapper
extends RefCounted

## Swaps imported model materials to shared palette-atlas materials and remaps UVs
## to the nearest swatch in tex_atlas_palette_1024.png.
## Used both at import time (palette_post_import.gd) and at runtime.

const PaletteAtlas := preload("res://scripts/world/palette_atlas.gd")

const MAT_PATHS := {
	"opaque": "res://assets/materials/mat_atlas_opaque.tres",
	"wood": "res://assets/materials/mat_atlas_wood.tres",
	"enamel": "res://assets/materials/mat_atlas_enamel.tres",
	"metal": "res://assets/materials/mat_atlas_metal.tres",
	"foliage": "res://assets/materials/mat_atlas_foliage.tres",
	"emissive": "res://assets/materials/mat_atlas_emissive.tres",
	"decal": "res://assets/materials/mat_atlas_decal.tres",
}

static var _mat_cache: Dictionary = {}


static func get_shared_material(category: String) -> StandardMaterial3D:
	var key := category if MAT_PATHS.has(category) else "opaque"
	if not _mat_cache.has(key) or _mat_cache[key] == null:
		_mat_cache[key] = load(MAT_PATHS[key])
	return _mat_cache[key] as StandardMaterial3D


static func is_shared_atlas_material(mat: Material) -> bool:
	if mat == null:
		return false
	for key in MAT_PATHS.keys():
		if mat == get_shared_material(key) or mat.resource_path == MAT_PATHS[key]:
			return true
	return false


static func get_all_shared_material_paths() -> Array[String]:
	var out: Array[String] = []
	for key in MAT_PATHS.keys():
		out.append(MAT_PATHS[key])
	return out


static func apply_to_scene(root: Node) -> void:
	if root == null:
		return
	if root is MeshInstance3D:
		_swap_mesh_instance(root as MeshInstance3D)
	for child in root.get_children():
		apply_to_scene(child)


static func _swap_mesh_instance(mi: MeshInstance3D) -> void:
	if mi.mesh == null:
		return
	var orig_mesh: Mesh = mi.mesh
	var surf_count := orig_mesh.get_surface_count()
	if surf_count == 0:
		return

	# Check if all surfaces already use shared atlas materials.
	var already_swapped := mi.material_override == null
	if already_swapped:
		for s in range(surf_count):
			var cur_mat := mi.get_active_material(s)
			if not is_shared_atlas_material(cur_mat):
				already_swapped = false
				break
	if already_swapped:
		return

	var new_mesh := ArrayMesh.new()
	new_mesh.resource_name = orig_mesh.resource_name

	for s in range(surf_count):
		var orig_mat := mi.get_active_material(s)
		var target_mat := _choose_material(orig_mat)
		var prim_type: Mesh.PrimitiveType = Mesh.PRIMITIVE_TRIANGLES
		if orig_mesh is ArrayMesh:
			prim_type = (orig_mesh as ArrayMesh).surface_get_primitive_type(s)
		var arrays: Array = orig_mesh.surface_get_arrays(s)
		if arrays.size() > Mesh.ARRAY_VERTEX and arrays[Mesh.ARRAY_VERTEX] is PackedVector3Array:
			var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			if not is_shared_atlas_material(orig_mat):
				arrays = _remap_surface_arrays(arrays, prim_type, verts.size(), orig_mat)
		new_mesh.add_surface_from_arrays(prim_type, arrays)
		new_mesh.surface_set_material(s, target_mat)
		mi.set_surface_override_material(s, null)

	mi.material_override = null
	mi.mesh = new_mesh


static func _choose_material(orig_mat: Material) -> StandardMaterial3D:
	if orig_mat == null:
		return get_shared_material("opaque")
	if is_shared_atlas_material(orig_mat):
		return orig_mat as StandardMaterial3D

	var mname := orig_mat.resource_name.to_lower()
	if _has_any(mname, ["emissive", "glow", "bulb", "lamp", "light", "flame", "neon"]):
		return get_shared_material("emissive")
	if _has_any(mname, ["leaf", "leaves", "foliage", "plant", "palm", "bush", "grass", "tree"]):
		return get_shared_material("foliage")
	if _has_any(mname, ["decal"]):
		return get_shared_material("decal")
	if _has_any(mname, ["metal", "copper", "steel", "iron", "brass", "chrome", "silver", "aluminum"]):
		return get_shared_material("metal")
	if _has_any(mname, ["wood", "crate", "plank", "bark", "timber"]):
		return get_shared_material("wood")
	if _has_any(mname, ["enamel", "tin", "sign", "paint"]):
		return get_shared_material("enamel")

	if orig_mat is BaseMaterial3D:
		var bm := orig_mat as BaseMaterial3D
		if bm.emission_enabled and bm.emission_energy_multiplier > 0.1:
			return get_shared_material("emissive")
		if bm.cull_mode == BaseMaterial3D.CULL_DISABLED:
			return get_shared_material("foliage")
		if bm.metallic >= 0.35:
			return get_shared_material("metal")
		if bm.roughness <= 0.50 and bm.metallic >= 0.05:
			return get_shared_material("enamel")

	return get_shared_material("opaque")


static func _remap_surface_arrays(arrays: Array, prim_type: Mesh.PrimitiveType, vert_count: int, orig_mat: Material) -> Array:
	var base_color := Color.WHITE
	var tex_img: Image = null
	if orig_mat is BaseMaterial3D:
		var bm := orig_mat as BaseMaterial3D
		base_color = bm.albedo_color
		if bm.albedo_texture != null:
			tex_img = bm.albedo_texture.get_image()
			if tex_img != null and tex_img.is_compressed():
				tex_img.decompress()

	if tex_img != null and arrays.size() > Mesh.ARRAY_TEX_UV and arrays[Mesh.ARRAY_TEX_UV] is PackedVector2Array:
		var src_uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
		var w := tex_img.get_width()
		var h := tex_img.get_height()
		if src_uvs.size() == vert_count and w > 0 and h > 0:
			if prim_type == Mesh.PRIMITIVE_TRIANGLES:
				return _remap_triangles_uniform(arrays, src_uvs, tex_img, w, h, base_color)
			var new_uvs := PackedVector2Array()
			new_uvs.resize(vert_count)
			for i in range(vert_count):
				new_uvs[i] = PaletteAtlas.get_uv_for_color(_sample_uv(tex_img, w, h, src_uvs[i]) * base_color)
			arrays[Mesh.ARRAY_TEX_UV] = new_uvs
			return arrays

	var flat_uv := PaletteAtlas.get_uv_for_color(base_color)
	var flat_uvs := PackedVector2Array()
	flat_uvs.resize(vert_count)
	for i in range(vert_count):
		flat_uvs[i] = flat_uv
	arrays[Mesh.ARRAY_TEX_UV] = flat_uvs
	return arrays


static func _sample_uv(img: Image, w: int, h: int, uv: Vector2) -> Color:
	var u := fposmod(uv.x, 1.0)
	var v := fposmod(uv.y, 1.0)
	var px := clampi(int(u * float(w - 1)), 0, w - 1)
	var py := clampi(int(v * float(h - 1)), 0, h - 1)
	return img.get_pixel(px, py)


static func _remap_triangles_uniform(
	arrays: Array,
	src_uvs: PackedVector2Array,
	img: Image,
	w: int,
	h: int,
	base_color: Color
) -> Array:
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var has_normals: bool = arrays.size() > Mesh.ARRAY_NORMAL and arrays[Mesh.ARRAY_NORMAL] is PackedVector3Array
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL] if has_normals else PackedVector3Array()
	var has_colors: bool = arrays.size() > Mesh.ARRAY_COLOR and arrays[Mesh.ARRAY_COLOR] is PackedColorArray
	var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR] if has_colors else PackedColorArray()
	var has_indices: bool = arrays.size() > Mesh.ARRAY_INDEX and arrays[Mesh.ARRAY_INDEX] is PackedInt32Array
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if has_indices else PackedInt32Array()

	var tri_count: int = (indices.size() / 3) if has_indices else (verts.size() / 3)
	var out_verts := PackedVector3Array()
	var out_uvs := PackedVector2Array()
	var out_normals := PackedVector3Array()
	var out_colors := PackedColorArray()
	out_verts.resize(tri_count * 3)
	out_uvs.resize(tri_count * 3)
	if has_normals:
		out_normals.resize(tri_count * 3)
	if has_colors:
		out_colors.resize(tri_count * 3)

	for t in range(tri_count):
		var i0: int = indices[t * 3] if has_indices else (t * 3)
		var i1: int = indices[t * 3 + 1] if has_indices else (t * 3 + 1)
		var i2: int = indices[t * 3 + 2] if has_indices else (t * 3 + 2)

		var c0 := _sample_uv(img, w, h, src_uvs[i0])
		var c1 := _sample_uv(img, w, h, src_uvs[i1])
		var c2 := _sample_uv(img, w, h, src_uvs[i2])
		var avg_col := Color(
			(c0.r + c1.r + c2.r) / 3.0,
			(c0.g + c1.g + c2.g) / 3.0,
			(c0.b + c1.b + c2.b) / 3.0,
			1.0
		) * base_color
		var swatch_uv := PaletteAtlas.get_uv_for_color(avg_col)

		var o0 := t * 3
		out_verts[o0] = verts[i0]
		out_verts[o0 + 1] = verts[i1]
		out_verts[o0 + 2] = verts[i2]
		out_uvs[o0] = swatch_uv
		out_uvs[o0 + 1] = swatch_uv
		out_uvs[o0 + 2] = swatch_uv
		if has_normals:
			out_normals[o0] = normals[i0]
			out_normals[o0 + 1] = normals[i1]
			out_normals[o0 + 2] = normals[i2]
		if has_colors:
			out_colors[o0] = colors[i0]
			out_colors[o0 + 1] = colors[i1]
			out_colors[o0 + 2] = colors[i2]

	var out_arrays: Array = []
	out_arrays.resize(Mesh.ARRAY_MAX)
	out_arrays[Mesh.ARRAY_VERTEX] = out_verts
	out_arrays[Mesh.ARRAY_TEX_UV] = out_uvs
	if has_normals:
		out_arrays[Mesh.ARRAY_NORMAL] = out_normals
	if has_colors:
		out_arrays[Mesh.ARRAY_COLOR] = out_colors
	return out_arrays


static func _has_any(haystack: String, needles: Array[String]) -> bool:
	for n in needles:
		if haystack.contains(n):
			return true
	return false
