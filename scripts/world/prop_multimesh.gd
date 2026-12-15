@tool
class_name PropMultiMesh
extends RefCounted

## Builds a MultiMeshInstance3D from a prop PackedScene or Mesh and an array of Transform3D,
## ensuring shared palette-atlas materials are applied so repeated props render in one draw call.

const PaletteSwapper := preload("res://scripts/world/palette_swapper.gd")


static func build_from_scene(
	prop_scene: PackedScene,
	transforms: Array[Transform3D],
	material_override: Material = null,
	apply_palette_swap: bool = true
) -> MultiMeshInstance3D:
	if prop_scene == null:
		push_error("PropMultiMesh.build_from_scene: prop_scene is null")
		return null

	var inst := prop_scene.instantiate()
	if apply_palette_swap:
		PaletteSwapper.apply_to_scene(inst)

	var mesh: Mesh = bake_scene_mesh(inst)
	inst.free()

	if mesh == null:
		push_error("PropMultiMesh.build_from_scene: no MeshInstance3D with mesh found")
		return null

	return build_from_mesh(mesh, transforms, material_override)


## Extracts and bakes all MeshInstance3D nodes in an instantiated scene into a single
## ArrayMesh with their relative node transforms applied, grouped by active material.
static func bake_scene_mesh(root: Node) -> Mesh:
	if root == null:
		return null
	var items: Array[Dictionary] = []
	_collect_meshes(root, Transform3D.IDENTITY, items, true)
	if items.is_empty():
		return null
	if items.size() == 1 and (items[0]["xform"] as Transform3D).is_equal_approx(Transform3D.IDENTITY):
		return (items[0]["mi"] as MeshInstance3D).mesh

	var by_mat: Dictionary = {}
	var mat_order: Array = []
	for item in items:
		var mi := item["mi"] as MeshInstance3D
		var xform := item["xform"] as Transform3D
		var src_mesh: Mesh = mi.mesh
		for s in range(src_mesh.get_surface_count()):
			var mat: Material = mi.get_active_material(s)
			var key: Variant = mat if mat != null else &"__null_mat__"
			if not by_mat.has(key):
				var st := SurfaceTool.new()
				st.begin(Mesh.PRIMITIVE_TRIANGLES)
				if mat != null:
					st.set_material(mat)
				by_mat[key] = st
				mat_order.append(key)
			var st_cur: SurfaceTool = by_mat[key]
			st_cur.append_from(src_mesh, s, xform)

	var out_mesh := ArrayMesh.new()
	for key in mat_order:
		var st_cur: SurfaceTool = by_mat[key]
		st_cur.commit(out_mesh)
	return out_mesh


static func _collect_meshes(node: Node, parent_xform: Transform3D, out: Array[Dictionary], is_root: bool) -> void:
	var xform := parent_xform
	if not is_root and node is Node3D:
		xform = parent_xform * (node as Node3D).transform
	if node is MeshInstance3D and (node as MeshInstance3D).mesh != null:
		out.append({"mi": node as MeshInstance3D, "xform": xform})
	for child in node.get_children():
		_collect_meshes(child, xform, out, false)


static func build_from_mesh(
	mesh: Mesh,
	transforms: Array[Transform3D],
	material_override: Material = null
) -> MultiMeshInstance3D:
	if mesh == null:
		push_error("PropMultiMesh.build_from_mesh: mesh is null")
		return null

	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = transforms.size()
	for i in range(transforms.size()):
		mm.set_instance_transform(i, transforms[i])

	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	if material_override != null:
		mmi.material_override = material_override
	return mmi


static func _find_first_mesh_instance(node: Node) -> MeshInstance3D:
	if node is MeshInstance3D:
		return node as MeshInstance3D
	for child in node.get_children():
		var found := _find_first_mesh_instance(child)
		if found != null:
			return found
	return null
