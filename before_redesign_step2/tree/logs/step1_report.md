# Redesign Step 1 Report

## Commits Pushed (`origin/main`)
- `bb418cf` — `Raise and scale down guide arrow over upgrade pads; verify touchtest headless` (Part B)
- `585e0b5` — `Add shared-atlas 3D import pipeline, MultiMesh helper, CC0 prop proof, and docs` (Part A)

## Part B Results (Carry-overs)
- **Guide arrow pad clearance (`scripts/loop/guide_arrow.gd`)**: Raised `upgrade_pad` target hover height from `y = 1.55` to `y = 2.45` and scaled `_arrow_mesh` to `Vector3(0.75, 0.75, 0.75)` when `_current_step == "upgrade_pad"` (leaving all other targets at `Vector3.ONE` and their original heights), so the pad label and cost chip remain unobstructed.
- **`data/economy.json` `_note` & `tests/menu_test.gd` header**: Confirmed both were already updated in `HEAD` (`3889a99`).
- **Touchtest headless verification (5 runs, `logs/step1_touch_1.txt` .. `logs/step1_touch_5.txt`)**:
  - Run 1: `TOUCHTEST_SUMMARY passed=26 failed=0 total=26`
  - Run 2: `TOUCHTEST_SUMMARY passed=26 failed=0 total=26`
  - Run 3: `TOUCHTEST_SUMMARY passed=26 failed=0 total=26`
  - Run 4: `TOUCHTEST_SUMMARY passed=26 failed=0 total=26`
  - Run 5: `TOUCHTEST_SUMMARY passed=26 failed=0 total=26`

## Part A: Shared-Atlas Import Pipeline
- **Shared palette atlas**: `tools/generate_palette_atlas.gd` generated `assets/textures/tex_atlas_palette_1024.png` (1024x1024, 8x8 grid, 48 swatches with subtle vertical gradients and 4 px border padding) from `data/palette_atlas.json`, with `scripts/world/palette_atlas.gd` (`PaletteAtlas`) for swatch UV lookup and nearest-color matching.
- **Shared atlas materials**: Created 7 `StandardMaterial3D` resources under `assets/materials/` (`mat_atlas_opaque.tres`, `mat_atlas_wood.tres`, `mat_atlas_enamel.tres`, `mat_atlas_metal.tres`, `mat_atlas_foliage.tres`, `mat_atlas_emissive.tres`, `mat_atlas_decal.tres`), all referencing `tex_atlas_palette_1024.png` with `vertex_color_use_as_albedo = true`.
- **Post-import & runtime swap**: `scripts/world/palette_swapper.gd` (`PaletteSwapper`) + `tools/import/palette_post_import.gd` (`EditorScenePostImport`) swap every surface material to the matching shared atlas material and remap UVs (per-triangle average color snapping for textured meshes, flat swatch UV for untextured meshes). Configured on the imported props' `.import` files (`materials/extract=0`, `meshes/generate_lods=true`, `meshes/create_shadow_meshes=true`, `meshes/light_baking=1`).
- **MultiMesh helper**: `scripts/world/prop_multimesh.gd` (`PropMultiMesh`) builds a `MultiMeshInstance3D` from a `PackedScene` or `Mesh` and `Array[Transform3D]` with shared atlas materials.
- **Proof on CC0 props**: Imported `assets/models/prp_food_crate_tomatoes.gltf`, `assets/models/prp_street_lantern.glb`, and `assets/models/prp_street_bench.glb`; created `scenes/world/import_pipeline_test.tscn` (3 props + 6-crate `MultiMeshInstance3D`); added `tests/import_pipeline_test.gd` (12 checks); and added a gated `IMPORT_PREVIEW_ENABLED` preview group on Stage 1 (`scripts/world/stage1_world.gd`).

## Final Headless Suite Results
- Load check (`--headless --path . --quit`): exit 0
- `feature_audit.gd`: `FEATURE_AUDIT_SUMMARY passed=51 failed=0 total=51`
- `upgrade_audit.gd`: `UPGRADE_AUDIT_SUMMARY passed=140 failed=0 total=140`
- `economy_sim.gd`:
  - `Gen 1: reached Stage 9 | time=6.11 h | stars_earned_total=17 | prestige_mult=x1.00`
  - `Gen 2: reached Stage 11 | time=8.59 h | stars_earned_total=94 | prestige_mult=x4.73`
  - `Gen 3: reached Stage 13 | time=9.77 h | stars_earned_total=370 | prestige_mult=x18.20`
  - `Gen 4: reached Stage 15 | time=11.72 h | stars_earned_total=1330 | prestige_mult=x66.50`
  - `Gen 5: reached Stage 16 | time=8.14 h | stars_earned_total=2991 | prestige_mult=x234.50`
  - `Gen 6: reached Stage 16 | time=8.69 h | stars_earned_total=6111 | prestige_mult=x525.18`
  - `SIM_TOTAL_HOURS=53.03`
- `flowtest.gd`: `FLOWTEST_SUMMARY passed=27 failed=0 total=27`
- `touchtest.gd` (run 1): `TOUCHTEST_SUMMARY passed=26 failed=0 total=26`
- `touchtest.gd` (run 2): `TOUCHTEST_SUMMARY passed=26 failed=0 total=26`
- `touchtest.gd` (run 3): `TOUCHTEST_SUMMARY passed=26 failed=0 total=26`
- `menu_test.gd`: `MENU_TEST_SUMMARY passed=16 failed=0 total=16`
- `import_pipeline_test.gd`: `IMPORT_PIPELINE_SUMMARY passed=12 failed=0 total=12`

## Documentation & Skill Paths
- `docs/import-pipeline.md` (linked from `docs/README.md`)
- `docs/testing.md`, `docs/AGENT_CONTEXT.md`
- `docs/tasks/004-redesign-step1-carryovers.md` & `docs/tasks/005-redesign-step1-import-pipeline.md` (linked from `docs/tasks/README.md`)
- `.agents/skills/import-asset/SKILL.md`

## Screenshots (`540x960`, offscreen `--position -4000,-4000`)
- `logs/step1_props_test_scene.png`
- `logs/step1_props_in_game.png`

## Uncommitted Leftovers
- `docs/tasks/005-task-docs-and-skills.md` (pre-existing uncommitted modification not created by this task; left untouched)
- `assets/fonts/*.ttf.import` and `icon.svg.import` (line-ending noise; left untouched)
- `assets/models/prp_street_lantern_tiny_treats_texture_1.png` (+ `.import`) auto-extracted during glTF import (unused by the swapped shared atlas material)
- Untracked `design_ref/`, `prompts/`, and Godot-generated `*.gd.uid` files

## Problems Hit & Fixes
- `PaletteSwapper._swap_mesh_instance` failed GDScript type inference on untyped `orig_mesh.surface_get_primitive_type(s)` and errored on `BoxMesh` (`PrimitiveMesh`); typed `orig_mesh: Mesh` and guarded `ArrayMesh` before calling `surface_get_primitive_type`.
- Per-vertex UV remapping on gradient-textured props caused cross-swatch interpolation stripes across faces; switched textured triangle remapping to per-triangle average color snapping (`_remap_triangles_uniform`).
