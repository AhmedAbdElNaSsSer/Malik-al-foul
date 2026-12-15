# 005 — Redesign Step 1: Shared-Atlas Import Pipeline

## What was done and why
- **Palette atlas (`data/palette_atlas.json`, `scripts/world/palette_atlas.gd`, `tools/generate_palette_atlas.gd`, `assets/textures/tex_atlas_palette_1024.png`)**: Built a 1024x1024 8x8 swatch atlas containing the redesign color palette (48 named swatches with subtle vertical gradients and 4 px border padding) plus a lookup and nearest-color matching helper.
- **Shared atlas materials (`assets/materials/mat_atlas_*.tres`)**: Created 7 shared `StandardMaterial3D` resources (`opaque`, `wood`, `enamel`, `metal`, `foliage`, `emissive`, `decal`) all referencing `tex_atlas_palette_1024.png` with `vertex_color_use_as_albedo = true`.
- **Post-import & runtime swap (`scripts/world/palette_swapper.gd`, `tools/import/palette_post_import.gd`)**: Implemented `PaletteSwapper.apply_to_scene()` and wired it into `EditorScenePostImport`. It selects the shared atlas material by material name/properties and remaps UVs to the nearest palette swatch (per-triangle uniform swatch snapping for textured meshes, flat swatch UV for untextured meshes).
- **MultiMesh helper (`scripts/world/prop_multimesh.gd`)**: Added `PropMultiMesh.build_from_scene()` and `build_from_mesh()` to batch repeated props into a single `MultiMeshInstance3D` draw call.
- **CC0 prop validation (`assets/models/`, `scenes/world/import_pipeline_test.tscn`, `tests/import_pipeline_test.gd`, `tests/capture_step1_props.gd`)**: Imported 3 CC0 props (`prp_food_crate_tomatoes.gltf`, `prp_street_lantern.glb`, `prp_street_bench.glb`) through the post-import pipeline, added a test scene with a 6-crate `MultiMeshInstance3D`, added a 12-check headless test suite, and added an `IMPORT_PREVIEW_ENABLED` preview group on Stage 1 (`scripts/world/stage1_world.gd`) without altering gameplay or blocking paths.

## Files touched
- `data/palette_atlas.json`
- `assets/textures/tex_atlas_palette_1024.png` (+ `.import`)
- `assets/materials/mat_atlas_opaque.tres`, `mat_atlas_wood.tres`, `mat_atlas_enamel.tres`, `mat_atlas_metal.tres`, `mat_atlas_foliage.tres`, `mat_atlas_emissive.tres`, `mat_atlas_decal.tres`
- `tools/generate_palette_atlas.gd`
- `tools/import/palette_post_import.gd`
- `scripts/world/palette_atlas.gd`, `scripts/world/palette_swapper.gd`, `scripts/world/prop_multimesh.gd`, `scripts/world/import_pipeline_test.gd`, `scripts/world/stage1_world.gd`
- `assets/models/prp_food_crate_tomatoes.gltf`, `crate_tomatoes.bin`, `restaurantbits_texture.png`, `prp_street_lantern.glb`, `prp_street_bench.glb` (+ `.import` files)
- `scenes/world/import_pipeline_test.tscn`
- `tests/import_pipeline_test.gd`, `tests/capture_step1_props.gd`
- `docs/import-pipeline.md`, `docs/README.md`, `docs/AGENT_CONTEXT.md`, `docs/testing.md`, `docs/tasks/005-redesign-step1-import-pipeline.md`, `docs/tasks/README.md`
- `.agents/skills/import-asset/SKILL.md`

## How to test (headless)
```text
godot --headless --path . --quit
godot --headless --path . --script tests/import_pipeline_test.gd
```
Offscreen screenshot verification:
```text
godot --path . --position -4000,-4000 --resolution 540x960 --script tests/capture_step1_props.gd
```

## Problems and fixes
- **GDScript type inference in `palette_swapper.gd`**: `orig_mesh.surface_get_primitive_type(s)` failed type inference when `orig_mesh` was untyped, and `PrimitiveMesh` (`BoxMesh`) lacks `surface_get_primitive_type`. Typed `orig_mesh: Mesh` and guarded `ArrayMesh` before calling `surface_get_primitive_type`.
- **Cross-swatch UV interpolation on gradient-textured props**: Per-vertex UV remapping caused triangles spanning a source gradient to interpolate across unrelated cells of the 8x8 atlas. Switched textured triangle remapping to per-triangle average color snapping (`_remap_triangles_uniform`), eliminating stripes on crate slats and lantern poles.

## Results
- `tests/import_pipeline_test.gd`: `IMPORT_PIPELINE_SUMMARY passed=12 failed=0 total=12` (exit 0).
- Offscreen captures `logs/step1_props_test_scene.png` and `logs/step1_props_in_game.png` rendered cleanly (540x960) with crisp per-triangle palette colors.
