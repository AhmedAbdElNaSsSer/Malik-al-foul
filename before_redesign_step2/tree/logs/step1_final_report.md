# Step 1 Final Report

## Commits Pushed to `origin/main`
- `2e7026e` — `Finish Step 1 import pipeline fixes, headless capture safety, uids, and docs`
- `a7ca34d` — `Record Step 1 commit hashes in task index`

## Changes Per Task
1. **Preview props visibility (`scripts/world/stage1_world.gd`)**:
   - Moved the `IMPORT_PREVIEW_ENABLED` group onto the open back sidewalk (`x = -0.35..0.95`, `z = -6.75..-5.90`, `y = 0.12`) between the ful cart and taameya stand, clear of all stations, customer queue slots, pads, player paths, and signs/awnings.
   - Scaled the bench (`prp_street_bench.glb`) to `2.2` (its unit-scale AABB is `0.665 x 0.242 x 0.316` m) with `y = 0.12 + 0.354`, lantern (`prp_street_lantern.glb`) to `0.65` with `y = 0.12 + 0.13`, and the 3-crate `MultiMesh` (`PreviewCrateMultiMesh`) to `0.40`. Uses the shared atlas material (`mat_atlas_opaque.tres`).
2. **Test scene framing (`scenes/world/import_pipeline_test.tscn`, `scripts/world/import_pipeline_test.gd`)**:
   - Positioned `Camera3D` at `(0.0, 5.8, 12.8)` (`fov = 48.0`) looking down at the scene center.
   - Scaled `CrateTomatoes` to `0.65` at `(-2.0, 0, -0.6)`, `StreetLantern` at `(0.0, 0.2, -1.2)`, `StreetBench` to `2.5` at `(2.0, 0.4, -0.6)`, and the 6-crate `MultiMesh` to `0.45` on a `1.2` m grid in front (`x = -1.2..1.2`, `z = 1.8..3.0`) so all 4 items are framed without overlap.
3. **Headless screenshot script (`tests/capture_step1_props.gd`)**:
   - Updated header command to `godot --headless --path . --script tests/capture_step1_props.gd`.
   - Tested `SubViewport` and `root` viewport capture under `--headless`; Godot's dummy renderer logs `texture_2d_get: Parameter "t" is null` and returns a null `Image`. Guarded `_try_save_viewport` on `DisplayServer.get_name() != "headless"` so screenshots are skipped cleanly without error, while still verifying `PreviewCrateMultiMesh` material and `GuideArrow` step (`upgrade_pad`).
4. **Offscreen instructions removed (`docs/tasks/005-redesign-step1-import-pipeline.md`, `tests/capture_step1_props.gd`)**:
   - Removed all `--position -4000,-4000` / offscreen window instructions and documented headless verification + screenshot skip under dummy renderer.
5. **Task doc numbering (`docs/tasks/005-redesign-step1-import-pipeline.md`, `docs/tasks/README.md`)**:
   - `005` was unique (CTO doc is `006`). Filled `Commits` column for row `005` with `585e0b5`, `920cc07`, `2e7026e`.
6. **Script `.uid` files committed**:
   - Committed `scripts/world/import_pipeline_test.gd.uid`, `scripts/world/palette_atlas.gd.uid`, `scripts/world/palette_swapper.gd.uid`, `scripts/world/prop_multimesh.gd.uid`, `tools/generate_palette_atlas.gd.uid`, `tools/import/palette_post_import.gd.uid`. Left `tests/*.gd.uid` untracked.
7. **Lantern texture check**:
   - `assets/models/prp_street_lantern_tiny_treats_texture_1.png` does not exist in `assets/models/`.
8. **`.gitignore` updated**:
   - Added `prompts/*.ps1` and `prompts/prompt-*.md` (all tracked `prompts/` files remain tracked).
9. **Step 1 task doc updated (`docs/tasks/005-redesign-step1-import-pipeline.md`)**:
   - Documented all fixes and headless test results.

## Screenshots
- Skipped under `--headless`: Godot's headless dummy renderer does not allocate viewport textures (`Viewport.get_texture().get_image()` returns null for both `root` and `SubViewport`).

## Headless Suite Results
- Load check (`godot --headless --path . --quit`): `EXIT=0`
- `import_pipeline_test.gd`: `IMPORT_PIPELINE_SUMMARY passed=12 failed=0 total=12` (`EXIT=0`)
- `capture_step1_props.gd`: `PreviewCrateMultiMesh surface_0_mat=res://assets/materials/mat_atlas_opaque.tres`, `GuideArrow step=upgrade_pad pos=(-3.391571, 2.084057, -2.097377)` (`EXIT=0`)
- `feature_audit.gd`: `FEATURE_AUDIT_SUMMARY passed=51 failed=0 total=51` (`EXIT=0`)
- `upgrade_audit.gd`: `UPGRADE_AUDIT_SUMMARY passed=140 failed=0 total=140` (`EXIT=0`)
- `flowtest.gd`: `FLOWTEST_SUMMARY passed=27 failed=0 total=27` (`EXIT=0`)
- `touchtest.gd` (#1): `TOUCHTEST_SUMMARY passed=26 failed=0 total=26` (`EXIT=0`)
- `touchtest.gd` (#2): `TOUCHTEST_SUMMARY passed=26 failed=0 total=26` (`EXIT=0`)
- `touchtest.gd` (#3): `TOUCHTEST_SUMMARY passed=26 failed=0 total=26` (`EXIT=0`)
- `menu_test.gd`: `MENU_TEST_SUMMARY passed=16 failed=0 total=16` (`EXIT=0`)
- `economy_sim.gd`:
  - `SIM_FIRST_HELPER_MIN=1.13`
  - `SIM_LONGEST_GAP_MIN=18.24`
  - `SIM_TOTAL_HOURS=53.03`
  - `SIM_TOTAL_SCOPE=6 prestige generations across 16 stages (Gen targets: 8,10,12,14,15,16)`
  - `SIM_SANITY_OK=true`
  - `SIM_ALL_PASSED=true`

## Final `git status -s`
```text
 M assets/fonts/Cairo-VariableFont_slnt,wght.ttf.import
 M assets/fonts/Inter-Italic-VariableFont_opsz,wght.ttf.import
 M assets/fonts/Inter-VariableFont_opsz,wght.ttf.import
 M assets/fonts/Lalezar-Regular.ttf.import
 M icon.svg.import
?? design_ref/16-ui-menus.png
?? design_ref/NEXT_MAIN_MENU.md
?? design_ref/QUOTA_RULES.md
?? design_ref/STOP_REDESIGN.md
?? design_ref/economy_numbers_r2.md
?? design_ref/redesign_spec.md
?? tests/capture_conveyor_screenshots.gd.uid
?? tests/capture_menu_screenshots.gd.uid
?? tests/capture_r2_screenshots.gd.uid
?? tests/capture_r3_screenshots.gd.uid
?? tests/capture_step1_props.gd.uid
?? tests/economy_sim.gd.uid
?? tests/feature_audit.gd.uid
?? tests/flowtest.gd.uid
?? tests/import_pipeline_test.gd.uid
?? tests/menu_test.gd.uid
?? tests/profile_upgraded.gd.uid
?? tests/review_shots.gd.uid
?? tests/touchtest.gd.uid
?? tests/upgrade_audit.gd.uid
```
