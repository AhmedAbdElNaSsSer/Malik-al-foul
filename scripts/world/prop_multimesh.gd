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

	var mi := _find_first_mesh_instance(inst)
	var mesh: Mesh = mi.mesh if mi != null else null
	inst.free()

	if mesh == null:
		push_error("PropMultiMesh.build_from_scene: no MeshInstance3D with mesh found")
		return null

	return build_from_mesh(mesh, transforms, material_override)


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
