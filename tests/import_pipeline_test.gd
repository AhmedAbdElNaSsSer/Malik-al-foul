extends SceneTree

## Headless verification of the shared-atlas import pipeline:
## - PaletteAtlas swatch lookup and nearest-color mapping
## - Shared atlas materials & tex_atlas_palette_1024.png
## - Post-import material swap on imported CC0 props
## - Runtime PaletteSwapper helper on untextured meshes
## - PropMultiMesh batching (instance count + shared material)
## - scenes/world/import_pipeline_test.tscn instantiation
## Run:
##   godot --headless --path . --script tests/import_pipeline_test.gd

const PaletteAtlas := preload("res://scripts/world/palette_atlas.gd")
const PaletteSwapper := preload("res://scripts/world/palette_swapper.gd")
const PropMultiMesh := preload("res://scripts/world/prop_multimesh.gd")

const ATLAS_TEX_PATH := "res://assets/textures/tex_atlas_palette_1024.png"
const TEST_SCENE_PATH := "res://scenes/world/import_pipeline_test.tscn"
const PROP_PATHS := [
	"res://assets/models/prp_food_crate_tomatoes.gltf",
	"res://assets/models/prp_street_lantern.glb",
	"res://assets/models/prp_street_bench.glb",
]

var _passed: int = 0
var _failed: int = 0


func _init() -> void:
	call_deferred("_run")


func _check(label: String, cond: bool, detail: String = "") -> void:
	if cond:
		_passed += 1
		print("PASS | %s" % label)
	else:
		_failed += 1
		print("FAIL | %s%s" % [label, (" (%s)" % detail) if not detail.is_empty() else ""])


func _collect_mesh_instances(node: Node, out: Array[MeshInstance3D]) -> void:
	if node is MeshInstance3D:
		out.append(node as MeshInstance3D)
	for child in node.get_children():
		_collect_mesh_instances(child, out)


func _run() -> void:
	# 1. PaletteAtlas data & texture
	var names := PaletteAtlas.get_swatch_names()
	_check("palette_atlas_has_swatches", names.size() >= 30, "count=%d" % names.size())
	var tex: Texture2D = load(ATLAS_TEX_PATH)
	_check("palette_atlas_texture_loads", tex != null and tex.get_width() == 1024 and tex.get_height() == 1024)
	var ink_uv := PaletteAtlas.get_swatch_uv("ink")
	_check("palette_atlas_uv_in_range", ink_uv.x > 0.0 and ink_uv.x < 1.0 and ink_uv.y > 0.0 and ink_uv.y < 1.0)
	var nearest := PaletteAtlas.find_nearest_swatch_name(Color.html("#B5703A"))
	_check("palette_atlas_nearest_copper", nearest == "copper", "got=%s" % nearest)

	# 2. Shared atlas materials
	var mat_paths := PaletteSwapper.get_all_shared_material_paths()
	_check("shared_materials_budget_le_8", mat_paths.size() <= 8 and mat_paths.size() >= 4, "count=%d" % mat_paths.size())
	var all_mats_ok := true
	for mp in mat_paths:
		var m := load(mp) as StandardMaterial3D
		if m == null or m.albedo_texture == null or m.albedo_texture.resource_path != ATLAS_TEX_PATH:
			all_mats_ok = false
			break
	_check("shared_materials_use_atlas_texture", all_mats_ok)

	# 3. Imported CC0 props use shared atlas materials (via post-import script)
	for ppath in PROP_PATHS:
		var packed := load(ppath) as PackedScene
		var inst := packed.instantiate() if packed != null else null
		var meshes: Array[MeshInstance3D] = []
		if inst != null:
			_collect_mesh_instances(inst, meshes)
		var surf_ok := meshes.size() > 0
		var surf_total := 0
		for mi in meshes:
			if mi.mesh == null:
				surf_ok = false
				continue
			for s in range(mi.mesh.get_surface_count()):
				surf_total += 1
				var mat := mi.get_active_material(s)
				if not PaletteSwapper.is_shared_atlas_material(mat):
					surf_ok = false
		_check("imported_prop_uses_shared_materials_%s" % ppath.get_file(), surf_ok and surf_total > 0, "meshes=%d surfaces=%d" % [meshes.size(), surf_total])
		if inst != null:
			inst.free()

	# 4. Runtime swap helper on an untextured MeshInstance3D
	var raw_box := BoxMesh.new()
	var raw_mat := StandardMaterial3D.new()
	raw_mat.albedo_color = Color.html("#B5703A")
	raw_mat.metallic = 0.6
	raw_box.surface_set_material(0, raw_mat)
	var raw_mi := MeshInstance3D.new()
	raw_mi.mesh = raw_box
	PaletteSwapper.apply_to_scene(raw_mi)
	var swapped_mat := raw_mi.get_active_material(0)
	_check("runtime_swap_replaces_material", swapped_mat == PaletteSwapper.get_shared_material("metal"))
	raw_mi.free()

	# 5. MultiMesh helper
	var crate_scene := load(PROP_PATHS[0]) as PackedScene
	var xforms: Array[Transform3D] = []
	for i in range(6):
		xforms.append(Transform3D(Basis.IDENTITY, Vector3(float(i), 0.0, 0.0)))
	var mmi := PropMultiMesh.build_from_scene(crate_scene, xforms)
	var mm_ok := mmi != null and mmi.multimesh != null and mmi.multimesh.instance_count == 6 and mmi.multimesh.mesh != null
	if mm_ok:
		var mm_mat := mmi.multimesh.mesh.surface_get_material(0)
		mm_ok = PaletteSwapper.is_shared_atlas_material(mm_mat)
	_check("prop_multimesh_builds_6_instances", mm_ok)
	if mmi != null:
		mmi.free()

	# 6. Test scene instantiates & populates CrateMultiMesh
	var test_packed := load(TEST_SCENE_PATH) as PackedScene
	var test_inst := test_packed.instantiate() if test_packed != null else null
	if test_inst != null:
		root.add_child(test_inst)
		await process_frame
		var cm := test_inst.get_node_or_null("CrateMultiMesh") as MultiMeshInstance3D
		_check("test_scene_has_crate_multimesh_6", cm != null and cm.multimesh != null and cm.multimesh.instance_count == 6)
		test_inst.queue_free()
		await process_frame
	else:
		_check("test_scene_has_crate_multimesh_6", false, "failed to load test scene")

	var total := _passed + _failed
	print("IMPORT_PIPELINE_SUMMARY passed=%d failed=%d total=%d" % [_passed, _failed, total])
	quit(0 if _failed == 0 else 1)
