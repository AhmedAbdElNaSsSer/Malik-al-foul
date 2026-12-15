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
godot --headless --path . --script tests/capture_step1_props.gd
```
Note: `tests/capture_step1_props.gd` runs headless (`--headless`), verifies `PreviewCrateMultiMesh` material and `GuideArrow` step (`upgrade_pad`), and skips PNG screenshot writes because Godot's headless dummy renderer does not allocate viewport textures.

## Problems and fixes
- **GDScript type inference in `palette_swapper.gd`**: `orig_mesh.surface_get_primitive_type(s)` failed type inference when `orig_mesh` was untyped, and `PrimitiveMesh` (`BoxMesh`) lacks `surface_get_primitive_type`. Typed `orig_mesh: Mesh` and guarded `ArrayMesh` before calling `surface_get_primitive_type`.
- **Cross-swatch UV interpolation on gradient-textured props**: Per-vertex UV remapping caused triangles spanning a source gradient to interpolate across unrelated cells of the 8x8 atlas. Switched textured triangle remapping to per-triangle average color snapping (`_remap_triangles_uniform`), eliminating stripes on crate slats and lantern poles.
- **Stage 1 preview prop placement & bench scale (`scripts/world/stage1_world.gd`)**: The bench GLB has a `0.665 x 0.242 x 0.316` m AABB at unit scale, making it look tiny at `0.65` scale, and the earlier placement overlapped the right edge and customer lane. Moved the `IMPORT_PREVIEW_ENABLED` group (bench at `2.2` scale, lantern at `0.65` scale, 3-crate `MultiMesh` at `0.40` scale) to the open back sidewalk (`x = -0.35..0.95`, `z = -6.75..-5.90`, `y = 0.12`) clear of all stations, queues, pads, and paths.
- **Test scene framing (`scenes/world/import_pipeline_test.tscn`, `scripts/world/import_pipeline_test.gd`)**: Adjusted `Camera3D` to `(0.0, 5.8, 12.8)` (`fov = 48.0`), scaled `StreetBench` to `2.5`, `CrateTomatoes` to `0.65`, and spaced the 6-crate `MultiMesh` (`0.45` scale) on a `1.2` m grid in front (`z = 1.8..3.0`) so all props and the 6-crate batch fit cleanly in frame.
- **Headless `capture_step1_props.gd` safety**: Removed offscreen window flags and guarded viewport texture reads when `DisplayServer.get_name() == "headless"` so the script exits cleanly with code 0 instead of looping on a null texture error.

## Results
- Load check (`godot --headless --path . --quit`): exit 0.
- `tests/import_pipeline_test.gd`: `IMPORT_PIPELINE_SUMMARY passed=12 failed=0 total=12` (exit 0).
- `tests/capture_step1_props.gd`: `PreviewCrateMultiMesh surface_0_mat=res://assets/materials/mat_atlas_opaque.tres`, `GuideArrow step=upgrade_pad` (exit 0; PNG screenshots skipped under headless dummy renderer).
- `tests/feature_audit.gd`: `FEATURE_AUDIT_SUMMARY passed=51 failed=0 total=51` (exit 0).
- `tests/upgrade_audit.gd`: `UPGRADE_AUDIT_SUMMARY passed=140 failed=0 total=140` (exit 0).
- `tests/flowtest.gd`: `FLOWTEST_SUMMARY passed=27 failed=0 total=27` (exit 0).
- `tests/touchtest.gd` (x3): `TOUCHTEST_SUMMARY passed=26 failed=0 total=26` (exit 0, all 3 runs).
- `tests/menu_test.gd`: `MENU_TEST_SUMMARY passed=16 failed=0 total=16` (exit 0).
- `tests/economy_sim.gd`: `SIM_FIRST_HELPER_MIN=1.13`, `SIM_LONGEST_GAP_MIN=18.24`, `SIM_TOTAL_HOURS=53.03`, `SIM_SANITY_OK=true`, `SIM_ALL_PASSED=true` (exit 0).
