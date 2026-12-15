# 007 — Redesign Step 2: Stage 1 World Rebuild

## What was done and why
- **Sourced & imported Stage 1 CC0 props (`assets/models/`)**: Added 13 new CC0 models from the project asset library (`prp_food_crate_buns.gltf`, `prp_food_crate_onions.gltf`, `prp_food_pot_stew.gltf`, `prp_furniture_stool.gltf`, `prp_furniture_table_round.gltf`, `prp_street_cart.glb`, `prp_street_lamp_post.glb`, `prp_street_parasol.glb`, `prp_street_planter.glb`, `prp_street_stall_green.glb`, `prp_street_stall_red.glb`, `prp_street_trashcan.glb`, `prp_vehicle_taxi.glb`, plus `Textures/colormap.png` for Kenney kits) through the shared-atlas post-import pipeline (`palette_post_import.gd`), alongside the existing `prp_food_crate_tomatoes.gltf`, `prp_street_bench.glb`, and `prp_street_lantern.glb`.
- **Multi-mesh & node-transform baking (`scripts/world/prop_multimesh.gd`)**: Added `PropMultiMesh.bake_scene_mesh()` and wired it into `PropMultiMesh.build_from_scene()` so props with multiple `MeshInstance3D` nodes (such as potted planters) or child node transforms (such as Poly Pizza 100x scale/rotation nodes) bake into a single `ArrayMesh` grouped by shared atlas material at 1:1 meter scale.
- **Stage 1 world rebuild (`scripts/world/stage1_world.gd`)**:
  - Rebuilt `_build_stage_1()` using the imported CC0 props batched per prop type via `PropMultiMesh.build_from_scene()` (`Stage1CrateTomatoesMultiMesh`, `Stage1CrateBunsMultiMesh`, `Stage1CrateOnionsMultiMesh`, `Stage1PotMultiMesh`, `Stage1StoolMultiMesh`, `Stage1PlanterMultiMesh`, `Stage1TrashcanMultiMesh`, `Stage1BenchMultiMesh`, `Stage1LanternMultiMesh`), plus hero props (neighboring stalls, street lamp post, bread cart, parked taxi, round table).
  - Preserved all gameplay positions from `StageLayouts.get_layout(1)` (`cart_pos`, `bakery_pos`, `taameya_pos`, `cook_spot`, `tables`, `counter_slots`, `waiting_area_center`, `trash_pos`, `pad_positions`, `upgrade_pad_slots`, `street_entry`, `street_exit`).
  - Added ground density details (`_add_stage1_ground_details()`): checkerboard tile apron around the dining table, storm drain grates, painted curb stripes, and asphalt cracks/patches at `y <= 0.004`.
  - Applied v2 golden-hour lighting for Stage 1 in `_apply_stage_lighting(1)` (`#FFC98A` directional sun at energy `1.20`, `#FFD9A6` ambient, `#7A5446` ground bounce, `shadow_blur = 2.0`, `glow_enabled = false`) and batched 25 additive unshaded billboard glow sprites (`Stage1GlowSprites` `MultiMeshInstance3D`, no depth write) on string lights, lanterns, and the street lamp.
- **Retired Step 1 preview & updated tests (`scripts/world/stage1_world.gd`, `tests/capture_step1_props.gd`)**: Removed `IMPORT_PREVIEW_ENABLED` / `_build_import_preview()` / `PreviewCrateMultiMesh` and updated `tests/capture_step1_props.gd` to verify `Stage1CrateTomatoesMultiMesh`.
- **Documentation & skill (`docs/testing.md`, `.agents/skills/run-tests/SKILL.md`, `docs/stages-and-world.md`, `docs/import-pipeline.md`, `.agents/skills/dress-stage/SKILL.md`, `docs/AGENT_CONTEXT.md`)**: Removed leftover offscreen-driver wording in testing docs so all tests/captures are strictly headless; documented the Stage 1 world rebuild, `PropMultiMesh.bake_scene_mesh()`, and the reusable `dress-stage` skill.

## Files touched
- `assets/models/prp_food_crate_buns.gltf`, `prp_food_crate_onions.gltf`, `prp_food_pot_stew.gltf`, `prp_furniture_stool.gltf`, `prp_furniture_table_round.gltf`, `prp_street_cart.glb`, `prp_street_lamp_post.glb`, `prp_street_parasol.glb`, `prp_street_planter.glb`, `prp_street_stall_green.glb`, `prp_street_stall_red.glb`, `prp_street_trashcan.glb`, `prp_vehicle_taxi.glb` (+ `.bin`, `.import`, `Textures/colormap.png` + `.import`)
- `scripts/world/prop_multimesh.gd`
- `scripts/world/stage1_world.gd`
- `tests/capture_step1_props.gd`
- `docs/testing.md`, `docs/stages-and-world.md`, `docs/import-pipeline.md`, `docs/AGENT_CONTEXT.md`, `docs/tasks/007-redesign-step2-stage1-world.md`, `docs/tasks/README.md`
- `.agents/skills/run-tests/SKILL.md`, `.agents/skills/dress-stage/SKILL.md`

## How to test (headless)
```text
godot --headless --path . --quit
godot --headless --path . --script tests/import_pipeline_test.gd
godot --headless --path . --script tests/capture_step1_props.gd
godot --headless --path . --script tests/feature_audit.gd
godot --headless --path . --script tests/upgrade_audit.gd
godot --headless --path . --script tests/flowtest.gd
godot --headless --path . --script tests/touchtest.gd
godot --headless --path . --script tests/menu_test.gd
godot --headless --path . --script tests/economy_sim.gd
godot --headless --path . --script tests/profile_upgraded.gd
```

## Problems and fixes
- **Missing external textures during headless import**: Kenney Fantasy Town Kit GLBs (`prp_street_cart.glb`, `prp_street_stall_red.glb`, `prp_street_stall_green.glb`) referenced `Textures/colormap.png` and Quaternius `Prop_ACUnit.gltf` referenced 16 MB of `T_Ornaments_*.png`. Copied the 11 KB `Textures/colormap.png` into `assets/models/Textures/` and dropped the heavy `Prop_ACUnit` model.
- **Trashcan material classification**: `trashcan-small` had a material name matching `light` in `PaletteSwapper._choose_material`, assigning `mat_atlas_emissive.tres`. Replaced it with `trashcan-isa` (`mat_atlas_enamel.tres`) and switched `taxi-kay` (rotated inside the GLB) to `kenney/car-kit/taxi.glb` (upright 1:1 scale).
- **Multi-mesh and child-transform props in `PropMultiMesh`**: Several imported GLBs store 100x scale/rotation on child nodes or split parts across multiple `MeshInstance3D` nodes (e.g., planter pot + plant). Added `PropMultiMesh.bake_scene_mesh()` using `SurfaceTool` grouped by active material so `MultiMeshInstance3D` renders all parts at true meter scale.

## Results
- Load check (`godot --headless --path . --quit`): exit 0.
- `tests/import_pipeline_test.gd`: `IMPORT_PIPELINE_SUMMARY passed=12 failed=0 total=12` (exit 0).
- `tests/capture_step1_props.gd`: `Stage1CrateTomatoesMultiMesh surface_0_mat=res://assets/materials/mat_atlas_opaque.tres`, `GuideArrow step=upgrade_pad` (exit 0; PNG screenshots skipped under headless dummy renderer).
- `tests/feature_audit.gd`: `FEATURE_AUDIT_SUMMARY passed=51 failed=0 total=51` (exit 0).
- `tests/upgrade_audit.gd`: `UPGRADE_AUDIT_SUMMARY passed=140 failed=0 total=140` (exit 0).
- `tests/flowtest.gd`: `FLOWTEST_SUMMARY passed=27 failed=0 total=27` (exit 0).
- `tests/touchtest.gd` (x3): `TOUCHTEST_SUMMARY passed=26 failed=0 total=26` (exit 0, all 3 runs).
- `tests/menu_test.gd`: `MENU_TEST_SUMMARY passed=16 failed=0 total=16` (exit 0).
- `tests/economy_sim.gd`: `SIM_FIRST_HELPER_MIN=1.13`, `SIM_LONGEST_GAP_MIN=18.24`, `SIM_TOTAL_HOURS=53.03`, `SIM_SANITY_OK=true`, `SIM_ALL_PASSED=true` (exit 0).
- `tests/profile_upgraded.gd` (headless dummy renderer): `PROFILE_RESULT avg_ms=8.33 p95_ms=8.37 worst_ms=8.73 frames_over_16ms=0/180 draw_calls=0 primitives=0 nodes=1798` (exit 0).
